import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/noyau/theme/classe_de_largeur.dart";

void main() {
  group("ClasseDeLargeur", () {
    test("classe les largeurs aux seuils attendus", () {
      expect(ClasseDeLargeur.depuisLargeur(280), ClasseDeLargeur.tresCompact);
      expect(ClasseDeLargeur.depuisLargeur(359.9), ClasseDeLargeur.tresCompact);
      expect(ClasseDeLargeur.depuisLargeur(360), ClasseDeLargeur.compact);
      expect(ClasseDeLargeur.depuisLargeur(599), ClasseDeLargeur.compact);
      expect(ClasseDeLargeur.depuisLargeur(600), ClasseDeLargeur.moyen);
      expect(ClasseDeLargeur.depuisLargeur(840), ClasseDeLargeur.etendu);
    });

    test("le rail lateral apparait des 600 dp et s'etend des 840 dp", () {
      expect(ClasseDeLargeur.compact.aRailLateral, isFalse);
      expect(ClasseDeLargeur.moyen.aRailLateral, isTrue);
      expect(ClasseDeLargeur.moyen.aRailEtendu, isFalse);
      expect(ClasseDeLargeur.etendu.aRailEtendu, isTrue);
    });

    test("les etiquettes disparaissent seulement sur tres petit ecran", () {
      expect(ClasseDeLargeur.tresCompact.aEtiquettesDeNavigation, isFalse);
      expect(ClasseDeLargeur.compact.aEtiquettesDeNavigation, isTrue);
    });
  });
}
