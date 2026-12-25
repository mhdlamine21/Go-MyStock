import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/noyau/types/montant.dart";

void main() {
  group("Montant", () {
    test("formate avec des espaces insecables et le symbole F", () {
      expect(const Montant(12500).formater(), "12 500 F");
      expect(const Montant(0).formater(), "0 F");
      expect(const Montant(999).formater(), "999 F");
      expect(const Montant(1000000).formater(), "1 000 000 F");
    });

    test("formate un montant negatif avec le signe moins devant", () {
      expect(const Montant(-2500).formater(), "-2 500 F");
    });

    test("additionne et soustrait", () {
      expect(const Montant(700) + const Montant(300), const Montant(1000));
      expect(const Montant(700) - const Montant(900), const Montant(-200));
      expect(-const Montant(50), const Montant(-50));
    });

    test("compare les montants", () {
      expect(const Montant(5) < const Montant(6), isTrue);
      expect(const Montant(6) >= const Montant(6), isTrue);
      expect(const Montant(5).compareTo(const Montant(5)), 0);
    });

    test("multiplie un prix par une quantite entiere", () {
      expect(const Montant(3500).fois(2), const Montant(7000));
      expect(const Montant(3500).fois(0), Montant.zero);
    });

    test("multiplie un prix au kilo par des grammes avec arrondi au franc", () {
      expect(const Montant(2500).fois(500, diviseur: 1000), const Montant(1250));
      expect(const Montant(2500).fois(1, diviseur: 1000), const Montant(3));
      expect(const Montant(2500).fois(3, diviseur: 1000), const Montant(8));
      expect(const Montant(1000).fois(1, diviseur: 3000), Montant.zero);
    });

    test("arrondit la moitie en s'eloignant de zero pour un montant negatif", () {
      expect(const Montant(-2500).fois(1, diviseur: 1000), const Montant(-3));
    });

    test("refuse un diviseur nul ou negatif", () {
      expect(() => const Montant(100).fois(1, diviseur: 0), throwsArgumentError);
      expect(() => const Montant(100).fois(1, diviseur: -5), throwsArgumentError);
    });

    test("calcule la remise en pourcentage arrondie au franc inferieur", () {
      expect(const Montant(10050).remiseEnPourcentage(10), const Montant(1005));
      expect(const Montant(999).remiseEnPourcentage(10), const Montant(99));
      expect(const Montant(999).apresRemiseEnPourcentage(10), const Montant(900));
      expect(const Montant(999).remiseEnPourcentage(0), Montant.zero);
      expect(const Montant(999).remiseEnPourcentage(100), const Montant(999));
    });

    test("refuse un pourcentage hors de 0 a 100", () {
      expect(() => const Montant(100).remiseEnPourcentage(-1), throwsArgumentError);
      expect(() => const Montant(100).remiseEnPourcentage(101), throwsArgumentError);
    });

    test("deux montants egaux ont le meme hash", () {
      expect(const Montant(42).hashCode, const Montant(42).hashCode);
      expect(const Montant(42) == const Montant(42), isTrue);
    });
  });
}
