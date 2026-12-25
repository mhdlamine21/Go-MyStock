import "package:go_mystock/noyau/securite/role.dart";

// matrice des droits : la meme que test/contrats/matrice_permissions.json
// un test compare les deux pour qu'elles ne divergent jamais
abstract final class PolitiqueDePermissions {
  static const Map<Role, Set<Permission>> MATRICE = {
    Role.gerant: {
      Permission.vendre,
      Permission.voirProduits,
      Permission.voirPrixAchat,
      Permission.voirMarges,
      Permission.creerOuModifierProduit,
      Permission.receptionner,
      Permission.declarerPerte,
      Permission.lancerInventaire,
      Permission.vendreLotExpire,
      Permission.annulerVente,
      Permission.accorderRemiseLibre,
      Permission.gererUtilisateurs,
      Permission.gererSynchronisation,
      Permission.consulterClotures,
      Permission.gererParametres,
    },
    Role.magasinier: {
      Permission.voirProduits,
      Permission.voirPrixAchat,
      Permission.creerOuModifierProduit,
      Permission.receptionner,
      Permission.declarerPerte,
      Permission.lancerInventaire,
    },
    Role.vendeur: {
      Permission.vendre,
      Permission.voirProduits,
    },
  };

  static bool autorise(Role role, Permission permission) {
    final permissionsDuRole = MATRICE[role];
    if (permissionsDuRole == null) {
      return false;
    }
    return permissionsDuRole.contains(permission);
  }
}
