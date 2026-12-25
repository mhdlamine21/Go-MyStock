import "package:go_mystock/fonctionnalites/inventaire/domaine/entites/erreurs_d_inventaire.dart";
import "package:go_mystock/fonctionnalites/inventaire/domaine/entites/inventaire.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/depots/depot_de_stock.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/erreurs_de_stock.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/lot.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/mouvement_de_stock.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/erreurs_de_vente.dart";
import "package:go_mystock/noyau/identifiants/generateur_d_identifiants.dart";
import "package:go_mystock/noyau/securite/politique_de_permissions.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/erreur_metier.dart";
import "package:go_mystock/noyau/types/quantite.dart";
import "package:go_mystock/noyau/types/resultat.dart";

// l'inventaire ne reecrit jamais le stock : chaque ecart devient un mouvement d'ajustement
// signe, le journal reste immuable et l'historique reste lisible
class EnregistrerInventaire {
  EnregistrerInventaire({
    required DepotDeStock depotDeStock,
    required Horloge horloge,
    required GenerateurDIdentifiants generateur,
  }) : _depotDeStock = depotDeStock,
       _horloge = horloge,
       _generateur = generateur;

  static const String MOTIF_PAR_DEFAUT = "ecart d'inventaire";

  final DepotDeStock _depotDeStock;
  final Horloge _horloge;
  final GenerateurDIdentifiants _generateur;

  Future<Resultat<ResumeDInventaire>> executer(DemandeDInventaire demande) async {
    final erreur = _verifier(demande);
    if (erreur != null) {
      return Echec<ResumeDInventaire>(erreur);
    }

    final lotsParDeclinaison = <String, List<LotDisponible>>{};
    final ecarts = <EcartDInventaire>[];
    for (final ligne in demande.lignes) {
      final lots = lotsParDeclinaison[ligne.declinaisonId] ??= await _depotDeStock
          .lotsDisponibles(ligne.declinaisonId);
      final lotTrouve = _trouverLot(lots, ligne.lotId);
      if (lotTrouve == null) {
        return Echec<ResumeDInventaire>(LotInconnu("lot ${ligne.lotId} inconnu pour ce produit"));
      }
      ecarts.add(
        EcartDInventaire(
          declinaisonId: ligne.declinaisonId,
          lotId: ligne.lotId,
          theorique: lotTrouve.stock,
          compte: ligne.quantiteComptee,
        ),
      );
    }

    final note = demande.note?.trim();
    var motif = MOTIF_PAR_DEFAUT;
    if (note != null && note.isNotEmpty) {
      motif = "$MOTIF_PAR_DEFAUT : $note";
    }
    final maintenant = _horloge.maintenant();
    final mouvements = <MouvementDeStock>[];
    for (final ecart in ecarts) {
      if (!ecart.aUnEcart) {
        continue;
      }
      final creation = MouvementDeStock.creer(
        id: _generateur.suivant(),
        boutiqueId: demande.boutiqueId,
        emplacementId: demande.emplacementId,
        declinaisonId: ecart.declinaisonId,
        lotId: ecart.lotId,
        type: TypeDeMouvement.ajustementInventaire,
        variation: ecart.ecart,
        horodatage: maintenant,
        utilisateurId: demande.utilisateurId,
        operationId: demande.inventaireId,
        motif: motif,
      );
      final erreurMouvement = creation.erreurOuNull;
      if (erreurMouvement != null) {
        return Echec<ResumeDInventaire>(erreurMouvement);
      }
      mouvements.add(creation.valeurOuNull!);
    }

    if (mouvements.isNotEmpty) {
      await _depotDeStock.enregistrerOperation(
        operationId: demande.inventaireId,
        mouvements: mouvements,
      );
    }
    return Succes<ResumeDInventaire>(ResumeDInventaire(ecarts: ecarts, mouvements: mouvements));
  }

  ErreurMetier? _verifier(DemandeDInventaire demande) {
    if (!PolitiqueDePermissions.autorise(demande.role, Permission.lancerInventaire)) {
      return const PermissionRefusee("ce role ne peut pas lancer d'inventaire");
    }
    if (demande.lignes.isEmpty) {
      return const InventaireInvalide("aucun comptage saisi");
    }
    final dejaVus = <String>{};
    for (final ligne in demande.lignes) {
      if (ligne.quantiteComptee < Quantite.zero) {
        return const InventaireInvalide("une quantite comptee ne peut pas etre negative");
      }
      final cle = "${ligne.declinaisonId}/${ligne.lotId}";
      if (!dejaVus.add(cle)) {
        return InventaireInvalide("le lot ${ligne.lotId} est compte deux fois");
      }
    }
    return null;
  }

  LotDisponible? _trouverLot(List<LotDisponible> lots, String lotId) {
    for (final lotDisponible in lots) {
      if (lotDisponible.lot.id == lotId) {
        return lotDisponible;
      }
    }
    return null;
  }
}
