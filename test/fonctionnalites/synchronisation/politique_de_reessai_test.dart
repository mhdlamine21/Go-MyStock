import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/operation_en_attente.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/services/politique_de_reessai.dart";

void main() {
  group("PolitiqueDeReessai", () {
    test("allonge le delai apres chaque echec", () {
      expect(PolitiqueDeReessai.delaiApres(1), const Duration(seconds: 30));
      expect(PolitiqueDeReessai.delaiApres(2), const Duration(minutes: 2));
      expect(PolitiqueDeReessai.delaiApres(3), const Duration(minutes: 10));
      expect(PolitiqueDeReessai.delaiApres(8), const Duration(minutes: 10));
    });

    test("garde l'operation en attente avant le troisieme echec", () {
      expect(PolitiqueDeReessai.statutApresEchec(1), StatutOperation.enAttente);
      expect(PolitiqueDeReessai.statutApresEchec(2), StatutOperation.enAttente);
    });

    test("bloque l'operation au troisieme echec", () {
      expect(PolitiqueDeReessai.statutApresEchec(3), StatutOperation.bloquee);
      expect(PolitiqueDeReessai.statutApresEchec(4), StatutOperation.bloquee);
    });
  });
}
