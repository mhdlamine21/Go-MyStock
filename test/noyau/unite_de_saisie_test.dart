import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/noyau/types/unite_de_saisie.dart";

void main() {
  test("les masses se convertissent en grammes", () {
    expect(UniteDeSaisie.kilo.enBase("1,5"), 1500);
    expect(UniteDeSaisie.gramme.enBase("750"), 750);
    expect(UniteDeSaisie.tonne.enBase("2"), 2000000);
  });

  test("les volumes et les longueurs aussi", () {
    expect(UniteDeSaisie.litre.enBase("0.5"), 500);
    expect(UniteDeSaisie.centilitre.enBase("33"), 330);
    expect(UniteDeSaisie.metre.enBase("2,25"), 225);
  });

  test("une saisie impossible est refusee", () {
    expect(UniteDeSaisie.piece.enBase("1,5"), isNull);
    expect(UniteDeSaisie.gramme.enBase("0"), isNull);
    expect(UniteDeSaisie.kilo.enBase("abc"), isNull);
  });

  test("chaque famille propose ses unites", () {
    expect(UniteDeSaisie.pour(FamilleDUnite.volume).length, 3);
  });

  test("un prix se ramene au kilo seulement s'il tombe juste", () {
    expect(UniteDeSaisie.tonne.convertirPrix(600000, UniteDeSaisie.kilo), 600);
    expect(UniteDeSaisie.tonne.convertirPrix(555555, UniteDeSaisie.kilo), isNull);
    expect(UniteDeSaisie.gramme.convertirPrix(2, UniteDeSaisie.kilo), 2000);
  });
}
