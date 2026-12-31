import "package:go_mystock/noyau/types/unite_de_saisie.dart";

// le stock est compte en pieces, grammes, millilitres ou centimetres
enum UniteDeBase {
  piece,
  gramme,
  millilitre,
  centimetre;

  // unite du prix affiche : piece, kilo, litre ou metre
  UniteDeSaisie get uniteDePrix {
    switch (this) {
      case UniteDeBase.piece:
        return UniteDeSaisie.piece;
      case UniteDeBase.gramme:
        return UniteDeSaisie.kilo;
      case UniteDeBase.millilitre:
        return UniteDeSaisie.litre;
      case UniteDeBase.centimetre:
        return UniteDeSaisie.metre;
    }
  }

  String get petitSymbole {
    switch (this) {
      case UniteDeBase.piece:
        return "";
      case UniteDeBase.gramme:
        return "g";
      case UniteDeBase.millilitre:
        return "ml";
      case UniteDeBase.centimetre:
        return "cm";
    }
  }

  int get diviseurDePrix => uniteDePrix.facteur;
}
