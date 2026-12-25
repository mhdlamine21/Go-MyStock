import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/noyau/types/quantite.dart";

void main() {
  group("Quantite", () {
    test("expose son signe", () {
      expect(const Quantite(3).estPositive, isTrue);
      expect(const Quantite(-3).estNegative, isTrue);
      expect(Quantite.zero.estZero, isTrue);
    });

    test("additionne, soustrait et inverse", () {
      expect(const Quantite(5) + const Quantite(7), const Quantite(12));
      expect(const Quantite(5) - const Quantite(7), const Quantite(-2));
      expect(-const Quantite(5), const Quantite(-5));
    });

    test("retourne le minimum de deux quantites", () {
      expect(Quantite.minimum(const Quantite(4), const Quantite(9)), const Quantite(4));
      expect(Quantite.minimum(const Quantite(9), const Quantite(4)), const Quantite(4));
      expect(Quantite.minimum(const Quantite(4), const Quantite(4)), const Quantite(4));
    });

    test("compare les quantites", () {
      expect(const Quantite(1) < const Quantite(2), isTrue);
      expect(const Quantite(2) > const Quantite(2), isFalse);
      expect(const Quantite(2) <= const Quantite(2), isTrue);
    });
  });
}
