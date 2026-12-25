import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/noyau/configuration/configuration_firebase.dart";
import "package:go_mystock/noyau/injection/initialisation_firebase.dart";
import "package:go_mystock/noyau/injection/surcharges_firebase.dart";

ConfigurationFirebase _creer({
  Environnement environnement = Environnement.dev,
  String cle = "cle",
  String projet = "gomystock-dev",
}) {
  return ConfigurationFirebase(
    environnement: environnement,
    cleDApi: cle,
    identifiantDApplication: "1:123:android:abc",
    numeroDExpediteur: "123",
    identifiantDeProjet: projet,
    stockage: "",
  );
}

void main() {
  group("ConfigurationFirebase", () {
    test("est valide quand tout est rempli et que le projet correspond", () {
      expect(_creer().estValide, isTrue);
    });

    test("est invalide sans cle d'api", () {
      final configuration = _creer(cle: "");
      expect(configuration.estValide, isFalse);
      expect(configuration.raisonDInvalidite, contains("incomplete"));
    });

    test("refuse un projet qui n'est pas celui de l'environnement", () {
      final configuration = _creer(environnement: Environnement.prod);
      expect(configuration.estValide, isFalse);
      expect(configuration.raisonDInvalidite, contains("ne correspond pas"));
    });

    test("sans fichier de configuration, la lecture donne une configuration invalide", () {
      expect(ConfigurationFirebase.depuisLEnvironnement().estValide, isFalse);
    });
  });

  group("initialisation", () {
    test("reste hors ligne avec une configuration invalide", () async {
      final etat = await initialiserFirebase(_creer(cle: ""));
      expect(etat.estPret, isFalse);
      expect(etat.raison, isNotNull);
    });

    test("aucune surcharge quand firebase n'est pas pret", () {
      expect(surchargesFirebase(const EtatDeFirebase(estPret: false)), isEmpty);
    });
  });
}
