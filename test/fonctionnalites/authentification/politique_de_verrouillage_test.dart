import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/authentification/domaine/services/politique_de_verrouillage.dart";

void main() {
  group("PolitiqueDeVerrouillage", () {
    test("pas de verrouillage avant 5 echecs", () {
      for (var echecs = 0; echecs < 5; echecs++) {
        expect(PolitiqueDeVerrouillage.dureeDeVerrouillage(echecs), isNull);
      }
    });

    test("30 s au cinquieme echec puis le delai double", () {
      expect(PolitiqueDeVerrouillage.dureeDeVerrouillage(5), const Duration(seconds: 30));
      expect(PolitiqueDeVerrouillage.dureeDeVerrouillage(6), const Duration(minutes: 1));
      expect(PolitiqueDeVerrouillage.dureeDeVerrouillage(7), const Duration(minutes: 2));
      expect(PolitiqueDeVerrouillage.dureeDeVerrouillage(8), const Duration(minutes: 4));
    });

    test("plafonne a 15 minutes", () {
      expect(PolitiqueDeVerrouillage.dureeDeVerrouillage(10), const Duration(minutes: 15));
      expect(PolitiqueDeVerrouillage.dureeDeVerrouillage(500), const Duration(minutes: 15));
    });

    test("essais restants", () {
      expect(PolitiqueDeVerrouillage.essaisRestants(0), 5);
      expect(PolitiqueDeVerrouillage.essaisRestants(4), 1);
      expect(PolitiqueDeVerrouillage.essaisRestants(9), 0);
    });
  });
}
