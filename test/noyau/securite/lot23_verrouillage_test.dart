import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/noyau/securite/garde_verrouillage.dart";

void main() {
  tearDown(GardeVerrouillage.reinitialiser);

  test("par defaut, quitter l'application doit verrouiller", () {
    expect(GardeVerrouillage.doitVerrouiller, isTrue);
    expect(GardeVerrouillage.estExempte, isFalse);
  });

  test("les activites systeme autorisees desactivent le verrouillage puis la grace expire", () async {
    var maintenant = DateTime.utc(2027, 1, 2, 10, 0, 0);
    GardeVerrouillage.configurerHorloge(() => maintenant);

    await GardeVerrouillage.executer(() async {
      expect(GardeVerrouillage.estExempte, isTrue);
      expect(GardeVerrouillage.doitVerrouiller, isFalse);
    });

    // juste apres le retour, le delai de grace evite une boucle de verrouillage
    expect(GardeVerrouillage.estExempte, isTrue);

    maintenant = maintenant.add(const Duration(seconds: 2));
    expect(GardeVerrouillage.doitVerrouiller, isTrue);
  });

  test("les exceptions imbriquees restent actives jusqu'a la derniere sortie", () async {
    await GardeVerrouillage.executer(() async {
      await GardeVerrouillage.executer(() async {
        expect(GardeVerrouillage.estExempte, isTrue);
      });
      expect(GardeVerrouillage.estExempte, isTrue);
    });
  });
}
