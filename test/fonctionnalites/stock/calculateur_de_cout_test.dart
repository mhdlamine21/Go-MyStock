import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/stock/domaine/services/calculateur_de_cout.dart";

void main() {
  int cout(int quantite, int total, int recue) {
    return CalculateurDeCout.coutDe(quantite: quantite, coutTotal: total, quantiteRecue: recue);
  }

  test("500 g d'un sac de 25 kg paye 15 000 F coutent 300 F", () {
    expect(cout(500, 15000, 25000), 300);
  });

  test("le lot entier coute son prix d'achat", () {
    expect(cout(25000, 15000, 25000), 15000);
  });

  test("le cout est arrondi au franc le plus proche", () {
    expect(cout(1, 100, 3), 33);
    expect(cout(2, 100, 3), 67);
  });

  test("un lot sans quantite recue ne coute rien", () {
    expect(cout(5, 100, 0), 0);
  });
}
