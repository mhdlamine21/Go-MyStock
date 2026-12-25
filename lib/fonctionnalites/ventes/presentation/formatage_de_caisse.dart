import "package:go_mystock/fonctionnalites/ventes/domaine/entites/ligne_de_panier.dart";

abstract final class FormatageDeCaisse {
  // une piece s'affiche « 3 », un poids en grammes s'affiche « 1,5 kg » ou « 250 g »
  static String quantite(LigneDePanier ligne) {
    final unites = ligne.quantite.unites;
    if (ligne.diviseurDePrix == 1) {
      return "$unites";
    }
    if (unites < 1000) {
      return "$unites g";
    }
    final kilos = unites / 1000;
    var texte = kilos.toStringAsFixed(3);
    while (texte.endsWith("0")) {
      texte = texte.substring(0, texte.length - 1);
    }
    if (texte.endsWith(".")) {
      texte = texte.substring(0, texte.length - 1);
    }
    return "${texte.replaceAll(".", ",")} kg";
  }
}
