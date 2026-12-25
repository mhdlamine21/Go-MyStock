import "package:go_mystock/noyau/types/montant.dart";

abstract final class FormatageDeCloture {
  // « Il manque 500 F », « Il y a 500 F en trop » ou « La caisse est juste »
  static String ecart(Montant ecart) {
    if (ecart.francs == 0) {
      return "La caisse est juste";
    }
    if (ecart.francs < 0) {
      return "Il manque ${(-ecart).formater()}";
    }
    return "Il y a ${ecart.formater()} en trop";
  }

  // les espaces et le texte vide valent zero, tout autre caractere qu'un chiffre est refuse
  static Montant? lireMontant(String texte) {
    final nettoye = texte.replaceAll(RegExp(r"\s"), "");
    if (nettoye.isEmpty) {
      return Montant.zero;
    }
    final valeur = int.tryParse(nettoye);
    if (valeur == null || valeur < 0) {
      return null;
    }
    return Montant(valeur);
  }
}
