import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/scan/domaine/services/normalisateur_de_code_barres.dart";

void main() {
  group("NormalisateurDeCodeBarres.nettoyer", () {
    test("retire espaces, tirets et retours a la ligne", () {
      expect(NormalisateurDeCodeBarres.nettoyer(" 611-0012 3456\r\n"), "61100123456");
    });

    test("garde les lettres des codes 128", () {
      expect(NormalisateurDeCodeBarres.nettoyer("AB-12c"), "AB12c");
    });

    test("rend null quand il ne reste rien", () {
      expect(NormalisateurDeCodeBarres.nettoyer(null), isNull);
      expect(NormalisateurDeCodeBarres.nettoyer("  - "), isNull);
    });

    test("refuse un contenu trop long, comme un qr code de page web", () {
      expect(NormalisateurDeCodeBarres.nettoyer("a" * 49), isNull);
      expect(NormalisateurDeCodeBarres.nettoyer("a" * 48), "a" * 48);
    });
  });
}
