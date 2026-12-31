import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/formatage_de_stock.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/saisies_de_catalogue.dart";
import "package:go_mystock/noyau/types/quantite.dart";

void main() {
  String afficher(int unites, UniteDeBase unite) {
    return FormatageDeStock.quantite(Quantite(unites), unite);
  }

  test("le stock s'affiche dans la bonne unite", () {
    expect(afficher(1500, UniteDeBase.millilitre), "1,5 L");
    expect(afficher(250, UniteDeBase.centimetre), "2,5 m");
    expect(afficher(2000000, UniteDeBase.gramme), "2 t");
  });

  test("la saisie suit l'unite du produit", () {
    expect(SaisiesDeCatalogue.quantite("1,5", UniteDeBase.millilitre), const Quantite(1500));
    expect(SaisiesDeCatalogue.quantite("3", UniteDeBase.centimetre), const Quantite(300));
    expect(SaisiesDeCatalogue.quantite("1,5", UniteDeBase.piece), isNull);
  });
}
