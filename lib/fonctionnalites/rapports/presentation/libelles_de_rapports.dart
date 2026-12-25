import "package:go_mystock/fonctionnalites/rapports/domaine/entites/periode_de_rapport.dart";

abstract final class LibellesDeRapports {
  static String periode(PeriodeDeRapport periode) {
    switch (periode) {
      case PeriodeDeRapport.aujourdhui:
        return "Aujourd'hui";
      case PeriodeDeRapport.septJours:
        return "7 jours";
      case PeriodeDeRapport.trenteJours:
        return "30 jours";
    }
  }

  static String nombreDeVentes(int nombre) {
    if (nombre == 1) {
      return "1 vente";
    }
    return "$nombre ventes";
  }

  static String nombreDeSorties(int nombre) {
    if (nombre == 1) {
      return "1 déclaration";
    }
    return "$nombre déclarations";
  }
}
