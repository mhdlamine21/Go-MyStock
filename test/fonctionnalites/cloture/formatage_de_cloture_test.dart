import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/cloture/presentation/formatage_de_cloture.dart";
import "package:go_mystock/noyau/types/montant.dart";

void main() {
  group("FormatageDeCloture", () {
    test("l'ecart se dit en phrase", () {
      expect(FormatageDeCloture.ecart(Montant.zero), "La caisse est juste");
      expect(FormatageDeCloture.ecart(const Montant(-500)), startsWith("Il manque"));
      expect(FormatageDeCloture.ecart(const Montant(200)), contains("en trop"));
    });

    test("lireMontant accepte les chiffres, les espaces et le vide", () {
      expect(FormatageDeCloture.lireMontant("12 500"), const Montant(12500));
      expect(FormatageDeCloture.lireMontant(""), Montant.zero);
      expect(FormatageDeCloture.lireMontant("  "), Montant.zero);
    });

    test("lireMontant refuse le texte et les negatifs", () {
      expect(FormatageDeCloture.lireMontant("12a"), isNull);
      expect(FormatageDeCloture.lireMontant("-5"), isNull);
    });
  });
}
