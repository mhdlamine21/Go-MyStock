import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/noyau/types/quantite.dart";

abstract final class FormatageDeStock {
  // « 12 », « 250 g », « 1,5 L », « 3 m » ou « 2 t »
  static String quantite(Quantite quantite, UniteDeBase unite) {
    final unites = quantite.unites;
    if (unite == UniteDeBase.piece) {
      return "$unites";
    }
    if (unites.abs() < unite.diviseurDePrix) {
      return "$unites ${unite.petitSymbole}";
    }
    if (unite == UniteDeBase.gramme && unites.abs() >= 1000000) {
      return "${_decimal(unites, 1000000)} t";
    }
    return "${_decimal(unites, unite.diviseurDePrix)} ${unite.uniteDePrix.symbole}";
  }

  static String _decimal(int unites, int facteur) {
    var texte = (unites / facteur).toStringAsFixed(3);
    while (texte.endsWith("0")) {
      texte = texte.substring(0, texte.length - 1);
    }
    if (texte.endsWith(".")) {
      texte = texte.substring(0, texte.length - 1);
    }
    return texte.replaceAll(".", ",");
  }
}
