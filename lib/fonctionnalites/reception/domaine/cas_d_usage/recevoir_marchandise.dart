import "package:go_mystock/fonctionnalites/reception/domaine/depots/depot_de_receptions.dart";
import "package:go_mystock/fonctionnalites/reception/domaine/entites/demande_de_reception.dart";
import "package:go_mystock/fonctionnalites/reception/domaine/entites/erreurs_de_reception.dart";
import "package:go_mystock/fonctionnalites/reception/domaine/entites/reception.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/lot.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/mouvement_de_stock.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/erreurs_de_vente.dart";
import "package:go_mystock/noyau/identifiants/generateur_d_identifiants.dart";
import "package:go_mystock/noyau/securite/politique_de_permissions.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";
import "package:go_mystock/noyau/types/erreur_metier.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/resultat.dart";

// chaque ligne recue cree un nouveau lot : un numero de lot identique recu deux fois reste
// deux lots, ce qui garde le fefo exact quand les dates different
class RecevoirMarchandise {
  RecevoirMarchandise({
    required DepotDeReceptions depotDeReceptions,
    required Horloge horloge,
    required GenerateurDIdentifiants generateur,
  }) : _depotDeReceptions = depotDeReceptions,
       _horloge = horloge,
       _generateur = generateur;

  final DepotDeReceptions _depotDeReceptions;
  final Horloge _horloge;
  final GenerateurDIdentifiants _generateur;

  Future<Resultat<Reception>> executer(DemandeDeReception demande) async {
    final maintenant = _horloge.maintenant();
    final aujourdhui = _horloge.aujourdhui();
    final erreur = _verifier(demande, aujourdhui);
    if (erreur != null) {
      return Echec<Reception>(erreur);
    }

    final lots = <Lot>[];
    final coutsParLot = <String, Montant>{};
    final mouvements = <MouvementDeStock>[];
    var valeurTotale = Montant.zero;
    final prefixeJour = _prefixeDuJour(aujourdhui);
    var compteur = await _depotDeReceptions.nombreDeLotsDuJour(
      boutiqueId: demande.boutiqueId,
      prefixe: prefixeJour,
    );

    for (final ligne in demande.lignes) {
      final lotId = _generateur.suivant();
      final numero = _numeroDeLot(ligne.numeroDeLot, prefixeJour, () {
        compteur += 1;
        return compteur;
      });
      lots.add(
        Lot(
          id: lotId,
          declinaisonId: ligne.declinaisonId,
          numeroDeLot: numero,
          dateDeReception: maintenant,
          datePeremption: ligne.datePeremption,
        ),
      );
      coutsParLot[lotId] = ligne.coutUnitaire;
      valeurTotale = valeurTotale + ligne.valeur;

      final creation = MouvementDeStock.creer(
        id: _generateur.suivant(),
        boutiqueId: demande.boutiqueId,
        emplacementId: demande.emplacementId,
        declinaisonId: ligne.declinaisonId,
        lotId: lotId,
        type: TypeDeMouvement.reception,
        variation: ligne.quantiteEnUnitesDeBase,
        horodatage: maintenant,
        utilisateurId: demande.utilisateurId,
        operationId: demande.receptionId,
      );
      final erreurMouvement = creation.erreurOuNull;
      if (erreurMouvement != null) {
        return Echec<Reception>(erreurMouvement);
      }
      mouvements.add(creation.valeurOuNull!);
    }

    final reception = Reception(
      id: demande.receptionId,
      lots: lots,
      coutsParLot: coutsParLot,
      mouvements: mouvements,
      valeurTotale: valeurTotale,
      fournisseurNom: _nettoyer(demande.fournisseurNom),
    );
    await _depotDeReceptions.enregistrerReception(reception);
    return Succes<Reception>(reception);
  }

  ErreurMetier? _verifier(DemandeDeReception demande, DateCalendaire aujourdhui) {
    if (!PolitiqueDePermissions.autorise(demande.role, Permission.receptionner)) {
      return const PermissionRefusee("ce role ne peut pas receptionner de marchandise");
    }
    if (demande.lignes.isEmpty) {
      return const ReceptionInvalide("la reception est vide");
    }
    for (final ligne in demande.lignes) {
      if (ligne.nombreDeConditionnements < 1 || ligne.tailleDuConditionnement < 1) {
        return ReceptionInvalide("${ligne.libelle} : la quantite doit etre positive");
      }
      if (ligne.coutUnitaire.estNegatif) {
        return ReceptionInvalide("${ligne.libelle} : le prix d'achat ne peut pas etre negatif");
      }
      if (ligne.diviseurDePrix < 1) {
        return ReceptionInvalide("${ligne.libelle} : diviseur de prix invalide");
      }
      final peremption = ligne.datePeremption;
      if (ligne.dateExpirationObligatoire && peremption == null) {
        return ReceptionInvalide("${ligne.libelle} : la date d'expiration est obligatoire");
      }
      if (peremption != null && peremption.estAvant(aujourdhui)) {
        return LotDejaExpire("${ligne.libelle} : la date de peremption est depassee");
      }
    }
    return null;
  }

  String _prefixeDuJour(DateCalendaire jour) {
    final annee = jour.annee.toString().padLeft(4, "0");
    final mois = jour.mois.toString().padLeft(2, "0");
    final numeroJour = jour.jour.toString().padLeft(2, "0");
    return "L-$annee$mois$numeroJour-";
  }

  String _numeroDeLot(String? saisi, String prefixe, int Function() prochainNumero) {
    final nettoye = _nettoyer(saisi);
    if (nettoye != null) {
      return nettoye;
    }
    final numero = prochainNumero().toString().padLeft(2, "0");
    return "$prefixe$numero";
  }

  String? _nettoyer(String? texte) {
    final nettoye = texte?.trim();
    if (nettoye == null || nettoye.isEmpty) {
      return null;
    }
    return nettoye;
  }
}
