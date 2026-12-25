import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/authentification/presentation/controleur_de_connexion.dart";
import "package:go_mystock/fonctionnalites/utilisateurs/presentation/champ_de_code.dart";
import "package:go_mystock/fonctionnalites/utilisateurs/presentation/controleur_des_utilisateurs.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";

import "../../../aide_base_en_memoire.dart";

void main() {
  late BaseLocale base;
  late ProviderContainer conteneur;

  ControleurDesUtilisateurs controleur() {
    return conteneur.read(fournisseurControleurDesUtilisateurs.notifier);
  }

  Future<void> ouvrirLaSessionDuGerant() async {
    final connexion = conteneur.read(fournisseurControleurDeConnexion.notifier);
    await connexion.demarrer();
    await connexion.configurer(nomDeBoutique: "Chez Awa", nomDuGerant: "Awa Diop", pin: "4827");
  }

  setUp(() {
    base = creerBaseEnMemoire();
    conteneur = ProviderContainer(
      overrides: [
        fournisseurBaseLocale.overrideWithValue(base),
        fournisseurHorloge.overrideWithValue(HorlogeFixe(DateTime.utc(2026, 10, 22, 8))),
      ],
    );
    addTearDown(() async {
      conteneur.dispose();
      await base.close();
    });
  });

  test("avec le bon code, le gerant cree un vendeur qui apparait dans la liste", () async {
    await ouvrirLaSessionDuGerant();
    final message = await controleur().creer(
      nom: "Moussa",
      role: Role.vendeur,
      pin: "2580",
      pinDuGerant: "4827",
    );
    expect(message, isNull);
    final etat = conteneur.read(fournisseurControleurDesUtilisateurs);
    expect(etat.utilisateurs.map((utilisateur) => utilisateur.nom), contains("Moussa"));
    expect(etat.messageDeSucces, contains("Moussa"));
  });

  test("un compte sans code local est signale dans la liste", () async {
    await ouvrirLaSessionDuGerant();
    await controleur().creer(
      nom: "Moussa",
      role: Role.vendeur,
      pin: "2580",
      pinDuGerant: "4827",
    );
    final moussa = conteneur
        .read(fournisseurControleurDesUtilisateurs)
        .utilisateurs
        .firstWhere((utilisateur) => utilisateur.nom == "Moussa");
    expect(conteneur.read(fournisseurControleurDesUtilisateurs).identifiantsSansCode, isEmpty);
    await (base.delete(base.credentielsLocaux)..where((t) => t.utilisateurId.equals(moussa.id)))
        .go();
    await controleur().charger();
    final etat = conteneur.read(fournisseurControleurDesUtilisateurs);
    expect(etat.identifiantsSansCode, {moussa.id});
  });

  test("un mauvais code de gerant refuse et ne cree rien", () async {
    await ouvrirLaSessionDuGerant();
    final message = await controleur().creer(
      nom: "Moussa",
      role: Role.vendeur,
      pin: "2580",
      pinDuGerant: "0000",
    );
    expect(message, contains("Code incorrect"));
    await controleur().charger();
    final noms = conteneur.read(fournisseurControleurDesUtilisateurs).utilisateurs;
    expect(noms.map((utilisateur) => utilisateur.nom), isNot(contains("Moussa")));
  });

  test("le nouveau vendeur se connecte avec son code, plus apres desactivation", () async {
    await ouvrirLaSessionDuGerant();
    await controleur().creer(
      nom: "Moussa",
      role: Role.vendeur,
      pin: "2580",
      pinDuGerant: "4827",
    );
    await controleur().charger();
    final moussa = conteneur
        .read(fournisseurControleurDesUtilisateurs)
        .utilisateurs
        .firstWhere((utilisateur) => utilisateur.nom == "Moussa");

    final verifier = conteneur.read(fournisseurVerifierPin);
    expect((await verifier.executer(utilisateurId: moussa.id, pin: "2580")).estSucces, isTrue);

    final message = await controleur().changerLeStatut(
      utilisateur: moussa,
      estActif: false,
      pinDuGerant: "4827",
    );
    expect(message, isNull);
    expect((await verifier.executer(utilisateurId: moussa.id, pin: "2580")).estSucces, isFalse);
  });

  test("reinitialiser le code remplace l'ancien", () async {
    await ouvrirLaSessionDuGerant();
    await controleur().creer(
      nom: "Moussa",
      role: Role.vendeur,
      pin: "2580",
      pinDuGerant: "4827",
    );
    await controleur().charger();
    final moussa = conteneur
        .read(fournisseurControleurDesUtilisateurs)
        .utilisateurs
        .firstWhere((utilisateur) => utilisateur.nom == "Moussa");

    final message = await controleur().reinitialiserLeCode(
      utilisateur: moussa,
      nouveauPin: "9173",
      pinDuGerant: "4827",
    );
    expect(message, isNull);
    final verifier = conteneur.read(fournisseurVerifierPin);
    expect((await verifier.executer(utilisateurId: moussa.id, pin: "9173")).estSucces, isTrue);
    expect((await verifier.executer(utilisateurId: moussa.id, pin: "2580")).estSucces, isFalse);
  });

  test("changer mon code exige le bon ancien code", () async {
    await ouvrirLaSessionDuGerant();
    final refuse = await controleur().changerMonCode(ancienPin: "0000", nouveauPin: "9173");
    expect(refuse, contains("Code incorrect"));

    final accepte = await controleur().changerMonCode(ancienPin: "4827", nouveauPin: "9173");
    expect(accepte, isNull);
    final session = conteneur.read(fournisseurSession)!;
    final verifier = conteneur.read(fournisseurVerifierPin);
    expect(
      (await verifier.executer(utilisateurId: session.utilisateurId, pin: "9173")).estSucces,
      isTrue,
    );
  });

  test("un code trop simple est refuse avec un message lisible", () async {
    await ouvrirLaSessionDuGerant();
    final message = await controleur().changerMonCode(ancienPin: "4827", nouveauPin: "1234");
    expect(message, contains("trop simple"));
  });

  test("sans session, aucune action n'est possible", () async {
    final message = await controleur().changerMonCode(ancienPin: "4827", nouveauPin: "9173");
    expect(message, contains("Session fermée"));
  });

  group("SaisiesDeCode", () {
    test("exige au moins 4 caracteres", () {
      expect(SaisiesDeCode.estComplet("123"), isFalse);
      expect(SaisiesDeCode.estComplet("1357"), isTrue);
      expect(SaisiesDeCode.erreurDeLongueur("12", libelle: "Code"), isNotNull);
      expect(SaisiesDeCode.erreurDeLongueur("1357", libelle: "Code"), isNull);
    });
  });
}
