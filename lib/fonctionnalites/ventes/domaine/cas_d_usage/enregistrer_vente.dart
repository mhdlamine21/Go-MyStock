import "package:go_mystock/fonctionnalites/stock/domaine/depots/depot_de_stock.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/lot.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/mouvement_de_stock.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/services/allocateur_fefo.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/depots/depot_de_ventes.dart";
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
import "package:go_mystock/noyau/types/resultat.dart";

class EnregistrerVente {
  EnregistrerVente({
    required DepotDeStock depotDeStock,
    required DepotDeVentes depotDeVentes,
    required Horloge horloge,
    required GenerateurDIdentifiants generateur,
  }) : _depotDeStock = depotDeStock,
       _depotDeVentes = depotDeVentes,
       _horloge = horloge,
       _generateur = generateur;

  final DepotDeStock _depotDeStock;
  final DepotDeVentes _depotDeVentes;
  final Horloge _horloge;
  final GenerateurDIdentifiants _generateur;

  Future<Resultat<ResumeDeVente>> executer(DemandeDeVente demande) async {
    final erreur = _verifierDroitsEtPanier(demande);
    if (erreur != null) {
      return Echec<ResumeDeVente>(erreur);
    }

    final totaux = CalculateurDeVente.calculer(lignes: demande.lignes, remise: demande.remise);
    if (totaux is Echec<TotauxDeVente>) {
      return Echec<ResumeDeVente>(totaux.erreur);
    }
    final totauxValides = (totaux as Succes<TotauxDeVente>).valeur;
    final peutAccorderLibrement = PolitiqueDePermissions.autorise(
      demande.role,
      Permission.accorderRemiseLibre,
    );
    final exigeApprobation = PolitiqueDeRemise.exigeApprobation(
      sousTotal: totauxValides.sousTotal,
      remiseMontant: totauxValides.remiseMontant,
    );
    if (exigeApprobation && !peutAccorderLibrement && !demande.remiseApprouvee) {
      return const Echec<ResumeDeVente>(RemiseAuDessusDuPlafond());
    }

    // une remise ne doit pas servir a passer sous un prix minimum
    final remiseSurArticleProtege =
        demande.remise != null && demande.lignes.any((ligne) => ligne.prixMinimum != null);
    final exigeCodePourPrix = remiseSurArticleProtege || demande.lignes.any((ligne) {
      return PolitiqueDePrix.evaluer(
        prixSaisi: ligne.prixUnitaire,
        prixSouhaite: ligne.prixSouhaite ?? ligne.prixUnitaire,
        prixMinimum: ligne.prixMinimum,
      ).exigeCodeGerant;
    });
    if (exigeCodePourPrix && !peutAccorderLibrement && !demande.remiseApprouvee) {
      return const Echec<ResumeDeVente>(PrixSousLeMinimum());
    }

    final maintenant = _horloge.maintenant();
    final aujourdhui = _horloge.aujourdhui();
    final motif = demande.motifDerogation?.trim();

    // les lots sont lus une fois par declinaison puis diminues au fil des lignes
    final lotsParDeclinaison = <String, List<LotDisponible>>{};
    final mouvements = <MouvementDeStock>[];
    final lignesDeVente = <LigneDeVente>[];
    final anomalies = <AnomalieDeStock>[];
    var aVenduUnLotExpire = false;

    for (final ligne in demande.lignes) {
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
        return Echec<ResumeDeVente>(plan.erreur);
      }
      final planValide = (plan as Succes<PlanDAllocation>).valeur;
      if (planValide.estBloqueParPeremption) {
        return Echec<ResumeDeVente>(
          VenteBloqueeParPeremption("${ligne.libelle} : seul du stock expire reste en rayon"),
        );
      }

      final aEnregistrer = planValide.lignesAEnregistrer;
      for (final allocation in aEnregistrer) {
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
          return Echec<ResumeDeVente>(creation.erreur);
        }
        mouvements.add((creation as Succes<MouvementDeStock>).valeur);
      }

      _diminuerLesLots(lots, aEnregistrer);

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
          allocations: aEnregistrer,
        ),
      );
    }

    if (anomalies.isNotEmpty && !peutAccorderLibrement && !demande.remiseApprouvee) {
      return const Echec<ResumeDeVente>(VenteAuDelaDuStock());
    }

    // la trace ne garde que l'approbation qui a reellement servi
    String? approuveePar;
    final accordNecessaire = exigeApprobation || exigeCodePourPrix || anomalies.isNotEmpty;
    if (accordNecessaire && !peutAccorderLibrement) {
      approuveePar = demande.approbateurId;
    }

    String? motifDeLaVente;
    if (aVenduUnLotExpire) {
      motifDeLaVente = motif;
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
      modeDePaiement: demande.modeDePaiement,
      statut: StatutDeVente.validee,
      clientNom: _nettoyer(demande.clientNom),
      motifDerogation: motifDeLaVente,
      remiseApprouveePar: approuveePar,
    );

    await _depotDeVentes.enregistrerVente(vente: vente, mouvements: mouvements);
    return Succes<ResumeDeVente>(ResumeDeVente(vente: vente, anomalies: anomalies));
  }

  ErreurMetier? _verifierDroitsEtPanier(DemandeDeVente demande) {
    if (!PolitiqueDePermissions.autorise(demande.role, Permission.vendre)) {
      return const PermissionRefusee("ce role ne peut pas vendre");
    }
    if (demande.derogationLotsExpires) {
      if (!PolitiqueDePermissions.autorise(demande.role, Permission.vendreLotExpire)) {
        return const PermissionRefusee("seul le gerant peut vendre un lot expire");
      }
      final motif = demande.motifDerogation?.trim();
      if (motif == null || motif.isEmpty) {
        return const DerogationInvalide("la vente d'un lot expire exige un motif");
      }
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

  String? _nettoyer(String? texte) {
    final nettoye = texte?.trim();
    if (nettoye == null || nettoye.isEmpty) {
      return null;
    }
    return nettoye;
  }
}
