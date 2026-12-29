import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/authentification/presentation/controleur_de_connexion.dart";
import "package:go_mystock/fonctionnalites/authentification/presentation/etat_de_connexion.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/securite/role.dart";

import "../../../aide_base_en_memoire.dart";

void main() {
  late BaseLocale base;
  late ProviderContainer conteneur;

  setUp(() {
    base = creerBaseEnMemoire();
    conteneur = ProviderContainer(
      overrides: [
        fournisseurBaseLocale.overrideWithValue(base),
      ],
    );
    addTearDown(() async {
      conteneur.dispose();
      await base.close();
    });
  });

  ControleurDeConnexion controleur() => conteneur.read(fournisseurControleurDeConnexion.notifier);
  EtatDeConnexion etat() => conteneur.read(fournisseurControleurDeConnexion);

  Future<void> saisir(String chiffres) async {
    for (final chiffre in chiffres.split("")) {
      controleur().ajouterChiffre(chiffre);
    }
    await controleur().valider();
  }

  Future<void> configurerEtVerrouiller() async {
    await controleur().demarrer();
    await controleur().configurer(
      nomDeBoutique: "Chez Awa",
      nomDuGerant: "Awa Diop",
      pin: "4827",
    );
    conteneur.read(fournisseurSession.notifier).fermer();
    await controleur().demarrer();
  }

  test("sur un appareil neuf, la premiere phase est la configuration", () async {
    await controleur().demarrer();
    expect(etat().phase, PhaseDeConnexion.configuration);
  });

  test("la configuration ouvre directement la session du gerant", () async {
    await controleur().demarrer();
    await controleur().configurer(
      nomDeBoutique: "Chez Awa",
      nomDuGerant: "Awa Diop",
      pin: "4827",
    );
    final session = conteneur.read(fournisseurSession);
    expect(session?.nomAffiche, "Awa Diop");
    expect(session?.role, Role.gerant);
    expect(session?.emplacementId, isNotEmpty);
  });

  test("une configuration invalide reste sur l'ecran avec un message", () async {
    await controleur().demarrer();
    await controleur().configurer(nomDeBoutique: "", nomDuGerant: "Awa", pin: "4827");
    expect(conteneur.read(fournisseurSession), isNull);
    expect(etat().messageDErreur, isNotNull);
    expect(etat().estEnVerification, isFalse);
  });

  test("avec un seul compte, on arrive directement sur la saisie du code", () async {
    await configurerEtVerrouiller();
    expect(etat().phase, PhaseDeConnexion.saisieDuPin);
    expect(etat().utilisateurChoisi?.nom, "Awa Diop");
  });

  test("un compte recu sans code reste dans le choix et explique quoi faire", () async {
    await configurerEtVerrouiller();
    await base.delete(base.credentielsLocaux).go();
    await controleur().demarrer();
    final compte = etat().utilisateurs.first;
    expect(etat().phase, PhaseDeConnexion.choixUtilisateur);
    expect(etat().identifiantsSansCode, {compte.id});
    controleur().choisir(compte);
    expect(etat().phase, PhaseDeConnexion.choixUtilisateur);
    expect(etat().messageDErreur, contains("gérant"));
  });

  test("un bon code ouvre la session", () async {
    await configurerEtVerrouiller();
    await saisir("4827");
    expect(conteneur.read(fournisseurSession)?.nomAffiche, "Awa Diop");
  });

  test("un mauvais code est efface et annonce les essais restants", () async {
    await configurerEtVerrouiller();
    await saisir("9999");
    expect(conteneur.read(fournisseurSession), isNull);
    expect(etat().chiffresSaisis, isEmpty);
    expect(etat().messageDErreur, contains("Encore 4 essais"));
  });

  test("cinq mauvais codes verrouillent le compte, meme avec le bon code ensuite", () async {
    await configurerEtVerrouiller();
    for (var i = 0; i < 5; i++) {
      await saisir("9999");
    }
    expect(etat().messageDErreur, contains("Réessayez dans"));
    await saisir("4827");
    expect(conteneur.read(fournisseurSession), isNull);
  });

  test("un code trop court n'est pas envoye a la verification", () async {
    await configurerEtVerrouiller();
    await saisir("48");
    expect(etat().messageDErreur, contains("au moins 4 chiffres"));
  });

  test("le code est limite a six chiffres", () async {
    await configurerEtVerrouiller();
    for (final chiffre in "12345678".split("")) {
      controleur().ajouterChiffre(chiffre);
    }
    expect(etat().chiffresSaisis.length, 6);
    controleur().effacerUnChiffre();
    expect(etat().chiffresSaisis.length, 5);
  });
}
