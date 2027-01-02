import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/credit/domaine/cas_d_usage/gerer_le_credit.dart";
import "package:go_mystock/fonctionnalites/credit/domaine/depots/depot_de_credit.dart";
import "package:go_mystock/fonctionnalites/credit/domaine/entites/client_credit.dart";
import "package:go_mystock/fonctionnalites/credit/domaine/services/calculateur_encaissement_credit.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/depots/depot_de_stock.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/lot.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/mouvement_de_stock.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/services/allocateur_fefo.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/demande_de_vente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/erreurs_de_vente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/services/calculateur_de_vente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/services/politique_de_prix.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/services/politique_de_remise.dart";
import "package:go_mystock/noyau/identifiants/generateur_d_identifiants.dart";
import "package:go_mystock/noyau/securite/politique_de_permissions.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/erreur_metier.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/resultat.dart";

// ecriture atomique : vente, lignes, mouvements, client et dette ensemble ou rien
abstract interface class ExecuteurVenteCredit {
  Future<void> enregistrerAtomiquement({
    required Vente vente,
    required List<MouvementDeStock> mouvements,
    ClientCredit? nouveauClient,
    Dette? nouvelleDette,
  });
}

@immutable
final class ResultatVenteAvecCredit {
  const ResultatVenteAvecCredit({
    required this.resume,
    required this.calcul,
    this.client,
    this.dette,
  });

  final ResumeDeVente resume;
  final CalculEncaissement calcul;
  final ClientCredit? client;
  final Dette? dette;
}

// Point d'entree unique pour enregistrer une vente (comptant ou Lebalma).
// On suit toujours 3 etapes :
// 1. Verifier toutes les regles (panier, remise, prix minimum, client, plafond, stock FEFO).
// 2. Si une regle echoue, on s'arrete avant de toucher la base.
// 3. Sinon, on ecrit vente, lignes, stock, client et dette dans une seule transaction.
class EnregistrerVenteAvecCredit {
  EnregistrerVenteAvecCredit({
    required DepotDeStock depotDeStock,
    required DepotDeCredit depotDeCredit,
    required GererLeCredit gererLeCredit,
    required ExecuteurVenteCredit executeur,
    required Horloge horloge,
    required GenerateurDIdentifiants generateur,
  }) : _depotDeStock = depotDeStock,
       _depotDeCredit = depotDeCredit,
       _gererLeCredit = gererLeCredit,
       _executeur = executeur,
       _horloge = horloge,
       _generateur = generateur;

  final DepotDeStock _depotDeStock;
  final DepotDeCredit _depotDeCredit;
  final GererLeCredit _gererLeCredit;
  final ExecuteurVenteCredit _executeur;
  final Horloge _horloge;
  final GenerateurDIdentifiants _generateur;

  Future<Resultat<ResultatVenteAvecCredit>> executer({
    required DemandeDeVente demande,
    required Montant montantRecu,
    List<String> idsPrioritaires = const [],
    String? clientNom,
    String? clientTelephone,
    String? clientIdExistant,
    Montant plafondParDefaut = const Montant(0),
    DateTime? echeance,
  }) async {
    final erreurPanier = _verifierDroitsEtPanier(demande);
    if (erreurPanier != null) {
      return Echec<ResultatVenteAvecCredit>(erreurPanier);
    }

    final totaux = CalculateurDeVente.calculer(lignes: demande.lignes, remise: demande.remise);
    if (totaux is Echec<TotauxDeVente>) {
      return Echec<ResultatVenteAvecCredit>(totaux.erreur);
    }
    final totauxValides = (totaux as Succes<TotauxDeVente>).valeur;
    final peutAccorderLibrement = PolitiqueDePermissions.autorise(
      demande.role,
      Permission.accorderRemiseLibre,
    );
    final estApprouveParGerant = peutAccorderLibrement || demande.remiseApprouvee;

    final exigeApprobationRemise = PolitiqueDeRemise.exigeApprobation(
      sousTotal: totauxValides.sousTotal,
      remiseMontant: totauxValides.remiseMontant,
    );
    if (exigeApprobationRemise && !estApprouveParGerant) {
      return const Echec<ResultatVenteAvecCredit>(RemiseAuDessusDuPlafond());
    }

    final remiseSurArticleProtege =
        demande.remise != null && demande.lignes.any((ligne) => ligne.prixMinimum != null);
    final exigeCodePourPrix = remiseSurArticleProtege ||
        demande.lignes.any((ligne) {
          return PolitiqueDePrix.evaluer(
            prixSaisi: ligne.prixUnitaire,
            prixSouhaite: ligne.prixSouhaite ?? ligne.prixUnitaire,
            prixMinimum: ligne.prixMinimum,
          ).exigeCodeGerant;
        });
    if (exigeCodePourPrix && !estApprouveParGerant) {
      return const Echec<ResultatVenteAvecCredit>(PrixSousLeMinimum());
    }

    // repartition paiement / credit via CalculateurEncaissementCredit existant
    final lignesAEncaisser = [
      for (final ligne in demande.lignes)
        LigneAEncaisser(
          declinaisonId: ligne.declinaisonId,
          libelle: ligne.libelle,
          montantLigne: ligne.total,
        ),
    ];
    final calcul = CalculateurEncaissementCredit.calculer(
      total: totauxValides.total,
      montantRecu: montantRecu,
      lignes: lignesAEncaisser,
      idsPrioritaires: idsPrioritaires,
    );

    // verification client + plafond AVANT toute ecriture
    ClientCredit? client;
    ClientCredit? nouveauClient;
    Dette? nouvelleDette;
    final maintenant = _horloge.maintenant();

    if (calcul.aUnResteAPayer) {
      client = await _trouverClient(
        boutiqueId: demande.boutiqueId,
        clientId: clientIdExistant,
        telephone: clientTelephone,
      );
      if (client == null) {
        final nomPropre = (clientNom ?? "").trim();
        final telPropre = (clientTelephone ?? "").trim();
        if (nomPropre.isEmpty) {
          return const Echec<ResultatVenteAvecCredit>(
            ClientCreditInvalide("le nom du client est obligatoire pour un credit"),
          );
        }
        if (GererLeCredit.normaliserTelephone(telPropre).isEmpty) {
          return const Echec<ResultatVenteAvecCredit>(
            ClientCreditInvalide("le telephone du client est obligatoire pour un credit"),
          );
        }
        nouveauClient = ClientCredit(
          id: _generateur.suivant(),
          boutiqueId: demande.boutiqueId,
          nom: nomPropre,
          telephone: telPropre,
          plafondCredit: plafondParDefaut,
          creeLe: maintenant.toUtc(),
        );
        client = nouveauClient;
      }

      var soldeActuel = Montant.zero;
      if (nouveauClient == null) {
        soldeActuel = await _gererLeCredit.calculerSoldeClient(client.id);
      }
      final nouveauSolde = Montant(soldeActuel.francs + calcul.resteAPayer.francs);
      final depasse = GererLeCredit.estPlafondDepasse(
        plafond: client.plafondCredit,
        nouveauSolde: nouveauSolde,
        montantAjoute: calcul.resteAPayer,
      );
      if (depasse && !estApprouveParGerant) {
        return Echec<ResultatVenteAvecCredit>(
          PlafondCreditDepasse(nouveauSolde: nouveauSolde, plafond: client.plafondCredit),
        );
      }

      nouvelleDette = Dette(
        id: _generateur.suivant(),
        boutiqueId: demande.boutiqueId,
        clientId: client.id,
        venteId: demande.venteId,
        montantInitial: calcul.resteAPayer,
        echeance: echeance?.toUtc(),
        statut: StatutDeDette.enCours,
        creeLe: maintenant.toUtc(),
      );
    }

    // allocation FEFO et verification stock AVANT toute ecriture
    final aujourdhui = _horloge.aujourdhui();
    final motif = demande.motifDerogation?.trim();
    final lotsParDeclinaison = <String, List<LotDisponible>>{};
    final mouvements = <MouvementDeStock>[];
    final lignesDeVente = <LigneDeVente>[];
    final anomalies = <AnomalieDeStock>[];
    var aVenduUnLotExpire = false;

    for (var i = 0; i < demande.lignes.length; i++) {
      final ligne = demande.lignes[i];
      final repartition = calcul.repartition[i];
      final lots = lotsParDeclinaison[ligne.declinaisonId] ??= List<LotDisponible>.of(
        await _depotDeStock.lotsDisponibles(ligne.declinaisonId),
      );
      final plan = AllocateurFefo.allouer(
        lots: lots,
        demandee: ligne.quantite,
        aujourdhui: aujourdhui,
        autoriserLotsExpires: demande.derogationLotsExpires,
      );
      if (plan is Echec<PlanDAllocation>) {
        return Echec<ResultatVenteAvecCredit>(plan.erreur);
      }
      final planValide = (plan as Succes<PlanDAllocation>).valeur;
      if (planValide.estBloqueParPeremption) {
        return Echec<ResultatVenteAvecCredit>(
          VenteBloqueeParPeremption("${ligne.libelle} : seul du stock expire reste en rayon"),
        );
      }

      for (final allocation in planValide.lignesAEnregistrer) {
        final lotAlloue = _trouverLot(lots, allocation.lotId);
        final estExpire = lotAlloue != null && lotAlloue.lot.estExpire(aujourdhui);
        String? motifDuMouvement;
        if (estExpire) {
          aVenduUnLotExpire = true;
          motifDuMouvement = motif;
        }
        final creation = MouvementDeStock.creer(
          id: _generateur.suivant(),
          boutiqueId: demande.boutiqueId,
          emplacementId: demande.emplacementId,
          declinaisonId: ligne.declinaisonId,
          lotId: allocation.lotId,
          type: TypeDeMouvement.vente,
          variation: -allocation.quantite,
          horodatage: maintenant,
          utilisateurId: demande.utilisateurId,
          operationId: demande.venteId,
          motif: motifDuMouvement,
        );
        if (creation is Echec<MouvementDeStock>) {
          return Echec<ResultatVenteAvecCredit>(creation.erreur);
        }
        mouvements.add((creation as Succes<MouvementDeStock>).valeur);
      }

      _diminuerLesLots(lots, planValide.lignesAEnregistrer);
      if (planValide.aUnDepassement) {
        anomalies.add(
          AnomalieDeStock(
            declinaisonId: ligne.declinaisonId,
            quantiteManquante: planValide.depassement,
            lotId: planValide.lotDuDepassementId,
          ),
        );
      }

      lignesDeVente.add(
        LigneDeVente(
          id: _generateur.suivant(),
          declinaisonId: ligne.declinaisonId,
          libelle: ligne.libelle,
          quantite: ligne.quantite,
          prixUnitaire: ligne.prixUnitaire,
          prixSouhaite: ligne.prixSouhaite,
          diviseurDePrix: ligne.diviseurDePrix,
          totalLigne: ligne.total,
          montantPaye: repartition.montantPaye,
          allocations: planValide.lignesAEnregistrer,
        ),
      );
    }

    if (anomalies.isNotEmpty && !estApprouveParGerant) {
      return const Echec<ResultatVenteAvecCredit>(VenteAuDelaDuStock());
    }

    // argent reellement garde en caisse (apres monnaie rendue)
    var recuNet = calcul.montantRecu.francs;
    if (recuNet > totauxValides.total.francs) {
      recuNet = totauxValides.total.francs;
    }

    String? approuveePar;
    final accordNecessaire = exigeApprobationRemise ||
        exigeCodePourPrix ||
        anomalies.isNotEmpty ||
        calcul.aUnResteAPayer;
    if (accordNecessaire && !peutAccorderLibrement) {
      approuveePar = demande.approbateurId;
    }

    String? motifDeLaVente;
    if (aVenduUnLotExpire) {
      motifDeLaVente = motif;
    }

    String? nomClientVente = client?.nom;
    if (nomClientVente == null) {
      final nettoye = demande.clientNom?.trim() ?? "";
      if (nettoye.isNotEmpty) {
        nomClientVente = nettoye;
      }
    }

    final vente = Vente(
      id: demande.venteId,
      boutiqueId: demande.boutiqueId,
      emplacementId: demande.emplacementId,
      utilisateurId: demande.utilisateurId,
      creeLe: maintenant,
      lignes: lignesDeVente,
      sousTotal: totauxValides.sousTotal,
      remiseMontant: totauxValides.remiseMontant,
      remisePourcentage: totauxValides.remisePourcentage,
      total: totauxValides.total,
      montantRecu: Montant(recuNet),
      modeDePaiement: demande.modeDePaiement,
      statut: StatutDeVente.validee,
      clientNom: nomClientVente,
      motifDerogation: motifDeLaVente,
      remiseApprouveePar: approuveePar,
    );

    await _executeur.enregistrerAtomiquement(
      vente: vente,
      mouvements: mouvements,
      nouveauClient: nouveauClient,
      nouvelleDette: nouvelleDette,
    );

    return Succes<ResultatVenteAvecCredit>(
      ResultatVenteAvecCredit(
        resume: ResumeDeVente(vente: vente, anomalies: anomalies),
        calcul: calcul,
        client: client,
        dette: nouvelleDette,
      ),
    );
  }

  Future<ClientCredit?> _trouverClient({
    required String boutiqueId,
    String? clientId,
    String? telephone,
  }) async {
    if (clientId != null && clientId.isNotEmpty) {
      final existant = await _depotDeCredit.trouverClient(clientId);
      if (existant != null && existant.boutiqueId == boutiqueId) {
        return existant;
      }
    }
    final telNormalise = GererLeCredit.normaliserTelephone(telephone ?? "");
    if (telNormalise.isEmpty) {
      return null;
    }
    final clients = await _depotDeCredit.listerClients(boutiqueId);
    for (final client in clients) {
      if (GererLeCredit.normaliserTelephone(client.telephone) == telNormalise) {
        return client;
      }
    }
    return null;
  }

  ErreurMetier? _verifierDroitsEtPanier(DemandeDeVente demande) {
    if (!PolitiqueDePermissions.autorise(demande.role, Permission.vendre)) {
      return const PermissionRefusee("ce role ne peut pas vendre");
    }
    if (demande.lignes.isEmpty) {
      return const PanierInvalide("le panier est vide");
    }
    for (final ligne in demande.lignes) {
      if (!ligne.quantite.estPositive) {
        return PanierInvalide("${ligne.libelle} : la quantite doit etre positive");
      }
      if (ligne.prixASaisir) {
        return PanierInvalide("${ligne.libelle} : saisissez le prix");
      }
      if (ligne.diviseurDePrix < 1) {
        return PanierInvalide("${ligne.libelle} : diviseur de prix invalide");
      }
    }
    return null;
  }

  LotDisponible? _trouverLot(List<LotDisponible> lots, String? lotId) {
    if (lotId == null) {
      return null;
    }
    for (final lotDisponible in lots) {
      if (lotDisponible.lot.id == lotId) {
        return lotDisponible;
      }
    }
    return null;
  }

  void _diminuerLesLots(List<LotDisponible> lots, List<LigneDAllocation> allocations) {
    for (final allocation in allocations) {
      final lotId = allocation.lotId;
      if (lotId == null) {
        continue;
      }
      final index = lots.indexWhere((lotDisponible) => lotDisponible.lot.id == lotId);
      if (index < 0) {
        continue;
      }
      final actuel = lots[index];
      lots[index] = LotDisponible(lot: actuel.lot, stock: actuel.stock - allocation.quantite);
    }
  }
}
