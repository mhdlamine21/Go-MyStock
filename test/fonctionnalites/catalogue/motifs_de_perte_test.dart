import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/catalogue/presentation/feuille_de_perte.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";

void main() {
  group("MotifsDePerte", () {
    test("chaque type propose des motifs et finit par « Autre »", () {
      for (final type in [TypeDeMouvement.perte, TypeDeMouvement.casse, TypeDeMouvement.don]) {
        final motifs = MotifsDePerte.pour(type);
        expect(motifs.length, 3);
        expect(motifs.last, MotifsDePerte.AUTRE);
      }
    });

    test("les libelles de type sont en francais", () {
      expect(MotifsDePerte.libelleDuType(TypeDeMouvement.perte), "Perte");
      expect(MotifsDePerte.libelleDuType(TypeDeMouvement.casse), "Casse");
      expect(MotifsDePerte.libelleDuType(TypeDeMouvement.don), "Don");
    });
  });
}
