import "package:go_mystock/fonctionnalites/stock/domaine/services/calculateur_de_cout.dart";
import "package:go_mystock/noyau/types/unite_de_saisie.dart";

abstract final class ResumeDeCout {
  static int coutUnitaire({
    required int coutTotal,
    required int quantiteEnBase,
    required int diviseur,
  }) {
    return CalculateurDeCout.coutParUniteDeVente(
      coutTotal: coutTotal,
      quantiteRecue: quantiteEnBase,
      diviseur: diviseur,
    );
  }

  static String nomLong(UniteDeSaisie unite) {
    switch (unite) {
      case UniteDeSaisie.piece:
        return "la pièce";
      case UniteDeSaisie.gramme:
        return "le gramme";
      case UniteDeSaisie.kilo:
        return "le kilo";
      case UniteDeSaisie.tonne:
        return "la tonne";
      case UniteDeSaisie.millilitre:
        return "le millilitre";
      case UniteDeSaisie.centilitre:
        return "le centilitre";
      case UniteDeSaisie.litre:
        return "le litre";
      case UniteDeSaisie.centimetre:
        return "le centimètre";
      case UniteDeSaisie.metre:
        return "le mètre";
    }
  }

  static String texte({
    required int coutUnitaire,
    required int prixDeVente,
    required UniteDeSaisie uniteDePrix,
  }) {
    final gain = prixDeVente - coutUnitaire;
    return "soit $coutUnitaire F ${nomLong(uniteDePrix)} · vendu $prixDeVente F · gain $gain F";
  }
}
