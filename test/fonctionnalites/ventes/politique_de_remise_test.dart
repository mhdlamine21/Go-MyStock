import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/ventes/domaine/services/politique_de_remise.dart";
import "package:go_mystock/noyau/types/montant.dart";

void main() {
  group("PolitiqueDeRemise", () {
    test("jusqu'a 10 % du total, aucune approbation", () {
      final exige = PolitiqueDeRemise.exigeApprobation(
        sousTotal: const Montant(10000),
        remiseMontant: const Montant(1000),
      );
      expect(exige, isFalse);
    });

    test("un franc au-dessus du plafond exige une approbation", () {
      final exige = PolitiqueDeRemise.exigeApprobation(
        sousTotal: const Montant(10000),
        remiseMontant: const Montant(1001),
      );
      expect(exige, isTrue);
    });

    test("sans remise ou sans total, rien a approuver", () {
      expect(
        PolitiqueDeRemise.exigeApprobation(
          sousTotal: const Montant(5000),
          remiseMontant: Montant.zero,
        ),
        isFalse,
      );
      expect(
        PolitiqueDeRemise.exigeApprobation(
          sousTotal: Montant.zero,
          remiseMontant: Montant.zero,
        ),
        isFalse,
      );
    });
  });
}
