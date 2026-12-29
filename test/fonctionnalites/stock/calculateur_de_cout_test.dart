import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/stock/domaine/services/calculateur_de_cout.dart";

void main() {
  int cout(int total, int recue, int diviseur) {
    return CalculateurDeCout.coutParUniteDeVente(
      coutTotal: total,
      quantiteRecue: recue,
      diviseur: diviseur,
    );
  }

  test("un sac de 25 kg paye 15 000 F revient a 600 F le kilo", () {
    expect(cout(15000, 25000, 1000), 600);
  });

  test("avec 2 kg perdus le kilo revient plus cher", () {
    expect(cout(15000, 23000, 1000), 652);
  });

  test("le cout a la piece est arrondi au franc le plus proche", () {
    expect(cout(100, 3, 1), 33);
    expect(cout(200, 3, 1), 67);
  });

  test("sans quantite recue le cout est nul", () {
    expect(cout(100, 0, 1), 0);
  });
}
