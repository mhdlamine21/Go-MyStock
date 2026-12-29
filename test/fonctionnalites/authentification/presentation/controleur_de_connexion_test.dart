import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/authentification/presentation/controleur_de_connexion.dart";
import "package:go_mystock/fonctionnalites/authentification/presentation/etat_de_connexion.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/identite_serveur.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/passerelle_d_identite.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/securite/role.dart";

import "../../../aide_base_en_memoire.dart";

class _IdentiteFausse implements IdentiteServeur {
  @override
  bool get estConnecte => false;

  @override
  Stream<bool> get changements => const Stream<bool>.empty();

  @override
  Future<void> connecterLeGerant({
    required String courriel,
    required String motDePasse,
    required bool estNouveauCompte,
  }) async {}

  @override
  Future<void> connecterEnAnonyme() async {}

  @override
  Future<void> deconnecter() async {}
}

class _PasserelleFausse implements PasserelleDIdentite {
  int codesEnvoyes = 0;
  String? dernierUtilisateurId;
  RefusDIdentite? refus;

  @override
  Future<AppareilRejoint> rejoindre({
    required String code,
    required String nomAppareil,
    required String utilisateurId,
    required String nomUtilisateur,
  }) async {
    codesEnvoyes++;
    dernierUtilisateurId = utilisateurId;
    final erreur = refus;
    if (erreur != null) {
      throw erreur;
    }
    return const AppareilRejoint(
      role: Role.vendeur,
      boutiqueId: "boutique-du-gerant",
      emplacementId: "emplacement-du-gerant",
      nomDeBoutique: "Chez Awa",
    );
  }

  @override
  Future<void> ouvrirLaBoutique({
    required String boutiqueId,
    required String emplacementId,
    required String nomDeBoutique,
    required String nomAppareil,
    required String utilisateurId,
    required String nomUtilisateur,
  }) async {}

  @override
  Future<CodeDEnrolement> creerUnCode(Role role) {
    throw UnimplementedError();
  }

  @override
  Future<List<AppareilDeLaBoutique>> lister() {
    throw UnimplementedError();
  }

  @override
  Future<void> revoquer(String appareilId) {
    throw UnimplementedError();
  }
}

void main() {
  late BaseLocale base;
  late ProviderContainer conteneur;
  late _PasserelleFausse passerelle;

  setUp(() {
    base = creerBaseEnMemoire();
    passerelle = _PasserelleFausse();
    conteneur = ProviderContainer(
      overrides: [
        fournisseurBaseLocale.overrideWithValue(base),
        fournisseurIdentiteServeur.overrideWithValue(_IdentiteFausse()),
        fournisseurPasserelleDIdentite.overrideWithValue(passerelle),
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

  test("un telephone invite ouvre une session avec l'identite de la boutique", () async {
    await controleur().demarrer();
    controleur().ouvrirLaRejointe();
    expect(etat().phase, PhaseDeConnexion.rejointe);
    await controleur().rejoindre(code: "12345678", nomDeLUtilisateur: "Moussa", pin: "4827");
    final session = conteneur.read(fournisseurSession);
    expect(session?.nomAffiche, "Moussa");
    expect(session?.role, Role.vendeur);
    expect(session?.boutiqueId, "boutique-du-gerant");
    expect(session?.emplacementId, "emplacement-du-gerant");
    expect(session?.utilisateurId, passerelle.dernierUtilisateurId);
  });

  test("un code secret trop simple n'envoie pas le code d'invitation", () async {
    await controleur().demarrer();
    await controleur().rejoindre(code: "12345678", nomDeLUtilisateur: "Moussa", pin: "1234");
    expect(passerelle.codesEnvoyes, 0);
    expect(conteneur.read(fournisseurSession), isNull);
    expect(etat().messageDErreur, isNotNull);
  });

  test("un code d'invitation refuse laisse l'ecran ouvert avec un message", () async {
    passerelle.refus = const RefusDIdentite(code: "permission-denied", message: "code expire");
    await controleur().demarrer();
    await controleur().rejoindre(code: "12345678", nomDeLUtilisateur: "Moussa", pin: "4827");
    expect(conteneur.read(fournisseurSession), isNull);
    expect(etat().messageDErreur, contains("expiré"));
    expect(etat().estEnVerification, isFalse);
  });
}
