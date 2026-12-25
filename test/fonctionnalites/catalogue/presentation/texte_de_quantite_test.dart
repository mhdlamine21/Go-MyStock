import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/saisies_de_catalogue.dart";

void main() {
  group("SaisiesDeCatalogue.texteDeQuantite", () {
    test("une piece reste un entier", () {
      expect(SaisiesDeCatalogue.texteDeQuantite(12, UniteDeBase.piece), "12");
    });

    test("un poids se remet en kilos avec la virgule", () {
      expect(SaisiesDeCatalogue.texteDeQuantite(1500, UniteDeBase.gramme), "1,5");
      expect(SaisiesDeCatalogue.texteDeQuantite(2000, UniteDeBase.gramme), "2");
      expect(SaisiesDeCatalogue.texteDeQuantite(250, UniteDeBase.gramme), "0,25");
    });

    test("le texte redonne la meme quantite une fois saisi", () {
      for (final grammes in [250, 1500, 2000, 12345]) {
        final texte = SaisiesDeCatalogue.texteDeQuantite(grammes, UniteDeBase.gramme);
        expect(SaisiesDeCatalogue.quantite(texte, UniteDeBase.gramme)?.unites, grammes);
      }
    });
  });
}
