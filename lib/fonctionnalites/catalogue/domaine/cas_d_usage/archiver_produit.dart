import "package:go_mystock/fonctionnalites/catalogue/domaine/depots/depot_de_produits.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/erreurs_de_catalogue.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/depots/depot_de_stock.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/erreurs_de_vente.dart";
import "package:go_mystock/noyau/securite/politique_de_permissions.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/resultat.dart";

// archiver retire le produit de la caisse et des listes sans toucher a son historique
// un stock restant, positif ou negatif, doit d'abord etre regle : sinon il serait invisible
class ArchiverProduit {
  ArchiverProduit({
    required DepotDeProduits depotDeProduits,
    required DepotDeStock depotDeStock,
    required Horloge horloge,
  }) : _depotDeProduits = depotDeProduits,
       _depotDeStock = depotDeStock,
       _horloge = horloge;

  final DepotDeProduits _depotDeProduits;
  final DepotDeStock _depotDeStock;
  final Horloge _horloge;

  Future<Resultat<void>> executer({
    required String declinaisonId,
    required String boutiqueId,
    required Role role,
  }) async {
    if (!PolitiqueDePermissions.autorise(role, Permission.creerOuModifierProduit)) {
      return const Echec<void>(PermissionRefusee("ce role ne peut pas archiver de produit"));
    }
    final fiche = await _depotDeProduits.trouverFiche(declinaisonId);
    if (fiche == null || fiche.boutiqueId != boutiqueId) {
      return const Echec<void>(ProduitInconnu());
    }
    if (fiche.estArchive) {
      return const Succes<void>(null);
    }
    final stock = await _depotDeStock.stockTotal(declinaisonId);
    if (!stock.estZero) {
      return const Echec<void>(
        ProduitEncoreEnStock("il reste du stock : declarez une perte ou un inventaire d'abord"),
      );
    }
    await _depotDeProduits.archiverProduit(
      declinaisonId: declinaisonId,
      modifieLe: _horloge.maintenant(),
    );
    return const Succes<void>(null);
  }
}
