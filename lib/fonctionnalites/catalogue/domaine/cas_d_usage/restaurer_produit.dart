import "package:go_mystock/fonctionnalites/catalogue/domaine/depots/depot_de_produits.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/erreurs_de_catalogue.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/erreurs_de_vente.dart";
import "package:go_mystock/noyau/securite/politique_de_permissions.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/resultat.dart";

// restaurer remet un produit archive en caisse et dans les listes
// son code-barres ne peut pas avoir ete repris : les archives comptent dans les controles
class RestaurerProduit {
  RestaurerProduit({required DepotDeProduits depotDeProduits, required Horloge horloge})
    : _depotDeProduits = depotDeProduits,
      _horloge = horloge;

  final DepotDeProduits _depotDeProduits;
  final Horloge _horloge;

  Future<Resultat<void>> executer({
    required String declinaisonId,
    required String boutiqueId,
    required Role role,
  }) async {
    if (!PolitiqueDePermissions.autorise(role, Permission.creerOuModifierProduit)) {
      return const Echec<void>(PermissionRefusee("ce role ne peut pas restaurer de produit"));
    }
    final fiche = await _depotDeProduits.trouverFiche(declinaisonId);
    if (fiche == null || fiche.boutiqueId != boutiqueId) {
      return const Echec<void>(ProduitInconnu());
    }
    if (!fiche.estArchive) {
      return const Succes<void>(null);
    }
    await _depotDeProduits.restaurerProduit(
      declinaisonId: declinaisonId,
      modifieLe: _horloge.maintenant(),
    );
    return const Succes<void>(null);
  }
}
