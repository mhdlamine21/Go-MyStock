import "package:go_mystock/noyau/securite/role.dart";

abstract final class LibellesDeRole {
  static String pour(Role role) {
    switch (role) {
      case Role.gerant:
        return "Gérant";
      case Role.magasinier:
        return "Magasinier";
      case Role.vendeur:
        return "Vendeur";
    }
  }
}
