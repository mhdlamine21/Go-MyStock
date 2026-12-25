import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/noyau/types/quantite.dart";

abstract final class FormatageDeStock {
  // « 12 » pour des pieces, « 250 g » ou « 1,5 kg » pour du poids
  static String quantite(Quantite quantite, UniteDeBase unite) {
    final unites = quantite.unites;
    if (unite == UniteDeBase.piece) {
      return "$unites";
    }
    if (unites.abs() < 1000) {
      return "$unites g";
    }
    var texte = (unites / 1000).toStringAsFixed(3);
    while (texte.endsWith("0")) {
      texte = texte.substring(0, texte.length - 1);
    }
    if (texte.endsWith(".")) {
      texte = texte.substring(0, texte.length - 1);
    }
    return "${texte.replaceAll(".", ",")} kg";
  }
}
