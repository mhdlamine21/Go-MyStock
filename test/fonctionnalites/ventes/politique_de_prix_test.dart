import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/ventes/domaine/services/politique_de_prix.dart";
import "package:go_mystock/noyau/types/montant.dart";

void main() {
  EvaluationDePrix evaluer(int prix) {
    return PolitiqueDePrix.evaluer(
      prixSaisi: Montant(prix),
      prixSouhaite: const Montant(1000),
      prixMinimum: const Montant(800),
      cout: const Montant(600),
    );
  }

  test("au prix souhaite ou au dessus, rien a signaler", () {
    expect(evaluer(1000).estNegocie, false);
    expect(evaluer(1200).ecart, 0);
  });

  test("sous le prix souhaite, le prix est negocie", () {
    expect(evaluer(900).estNegocie, true);
    expect(evaluer(900).ecart, 100);
    expect(evaluer(900).exigeCodeGerant, false);
  });

  test("sous le minimum, le code du gerant est exige", () {
    expect(evaluer(800).exigeCodeGerant, false);
    expect(evaluer(799).exigeCodeGerant, true);
  });

  test("sous le cout, la vente est a perte", () {
    expect(evaluer(600).estAPerte, false);
    expect(evaluer(599).estAPerte, true);
  });

  test("un prix nul est refuse", () {
    expect(evaluer(0).estValide, false);
  });
}
