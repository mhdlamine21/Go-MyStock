import "package:firebase_core/firebase_core.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/authentification/domaine/depots/service_d_authentification_cloud.dart";
import "package:go_mystock/fonctionnalites/authentification/donnees/service_d_authentification_firebase.dart";
import "package:go_mystock/fonctionnalites/authentification/presentation/controleur_de_connexion.dart";
import "package:go_mystock/fonctionnalites/authentification/presentation/etat_de_connexion.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/securite/role.dart";

import "../../aide_base_en_memoire.dart";

class _StockageLot1 implements StockageAuthentificationCloud {
  IdentiteCloud? sessionActive;
  IdentiteCloud? reponseGoogle;
  bool emailVerifie = false;
  int envoisVerification = 0;
  final Map<String, CompteCloud> comptes = {};
  final Map<String, Map<String, Object?>> boutiques = {};
  final Set<String> emailsExistants = {};

  @override
  IdentiteCloud? get identiteActuelle => sessionActive;

  @override
  Future<IdentiteCloud> creerUtilisateurPrincipal({
    required String email,
    required String motDePasse,
  }) async {
    if (emailsExistants.contains(email)) {
      throw FirebaseException(plugin: "firebase_auth", code: "email-already-in-use");
    }
    emailsExistants.add(email);
    final identite = IdentiteCloud(
      uid: "uid-$email",
      email: email,
      nomAffiche: "",
      emailVerifie: emailVerifie,
    );
    sessionActive = identite;
    return identite;
  }

  @override
  Future<IdentiteCloud> connecterUtilisateurPrincipal({
    required String email,
    required String motDePasse,
  }) async {
    if (!emailsExistants.contains(email)) {
      throw FirebaseException(plugin: "firebase_auth", code: "invalid-credential");
    }
    final identite = IdentiteCloud(
      uid: "uid-$email",
      email: email,
      nomAffiche: "",
      emailVerifie: emailVerifie,
    );
    sessionActive = identite;
    return identite;
  }

  @override
  Future<void> envoyerEmailDeVerification() async {
    envoisVerification += 1;
  }

  @override
  Future<bool> rechargerEtVerifierEmail() async {
    return emailVerifie;
  }

  @override
  Future<IdentiteCloud?> connecterAvecGoogle() async {
    sessionActive = reponseGoogle;
    return reponseGoogle;
  }

  @override
  Future<IdentiteCloud> creerUtilisateurSecondaire({
    required String email,
    required String motDePasse,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<void> creerBoutiqueEtCompteAtomiquement({
    required String boutiqueId,
    required String nomDeBoutique,
    required CompteCloud compteGerant,
  }) async {
    boutiques[boutiqueId] = {"id": boutiqueId, "nom": nomDeBoutique};
    comptes[compteGerant.uid] = compteGerant;
  }

  @override
  Future<void> creerCompteMembre({required CompteCloud compte}) async {
    comptes[compte.uid] = compte;
  }

  @override
  Future<CompteCloud?> lireCompte(String uid) async {
    return comptes[uid];
  }

  @override
  Future<void> deconnecter() async {
    sessionActive = null;
  }
}

void main() {
  late BaseLocale base;
  late _StockageLot1 stockage;
  late ProviderContainer conteneur;

  setUp(() {
    base = creerBaseEnMemoire();
    stockage = _StockageLot1();
    conteneur = ProviderContainer(
      overrides: [
        fournisseurBaseLocale.overrideWithValue(base),
        fournisseurServiceAuthentificationCloud.overrideWithValue(
          ServiceDAuthentificationFirebase(stockage),
        ),
      ],
    );
    addTearDown(() async {
      conteneur.dispose();
      await base.close();
    });
  });

  ControleurDeConnexion controleur() {
    return conteneur.read(fournisseurControleurDeConnexion.notifier);
  }

  EtatDeConnexion etat() {
    return conteneur.read(fournisseurControleurDeConnexion);
  }

  test("google existant sur un nouvel appareil passe au nouveau code sans planter", () async {
    stockage.reponseGoogle = const IdentiteCloud(
      uid: "g-existant",
      email: "moussa@gmail.com",
      nomAffiche: "Moussa",
    );
    stockage.comptes["g-existant"] = const CompteCloud(
      uid: "g-existant",
      email: "moussa@gmail.com",
      boutiqueId: "b-1",
      nom: "Moussa",
      role: Role.gerant,
      estActif: true,
    );

    await controleur().connecterParGoogle(nomDeBoutique: "", nomDuGerant: "", pin: "");

    expect(etat().phase, PhaseDeConnexion.nouveauCode);
    expect(etat().messageDErreur, isNull);
    expect(etat().estEnVerification, isFalse);
  });

  test("google nouveau compte va aux informations de la boutique", () async {
    stockage.reponseGoogle = const IdentiteCloud(
      uid: "g-nouveau",
      email: "awa@gmail.com",
      nomAffiche: "Awa Diop",
    );

    await controleur().connecterParGoogle(nomDeBoutique: "", nomDuGerant: "", pin: "");

    expect(etat().phase, PhaseDeConnexion.detailsBoutique);
    expect(etat().nomPropose, "Awa Diop");
  });

  test("mots de passe differents refuses a l'etape A", () async {
    await controleur().commencerInscriptionEmail(
      email: "awa@boutique.sn",
      motDePasse: "secret123",
      confirmation: "secret456",
    );

    expect(etat().messageDErreur, contains("pas identiques"));
    expect(stockage.envoisVerification, 0);
  });

  test("email non verifie reste sur l'etape B puis passe a l'etape C apres clic", () async {
    await controleur().commencerInscriptionEmail(
      email: "awa@boutique.sn",
      motDePasse: "secret123",
      confirmation: "secret123",
    );
    expect(etat().phase, PhaseDeConnexion.verificationEmail);
    expect(stockage.envoisVerification, 1);

    await controleur().verifierLienEmail();
    expect(etat().phase, PhaseDeConnexion.verificationEmail);
    expect(etat().messageDErreur, contains("pas encore vérifié"));

    stockage.emailVerifie = true;
    await controleur().verifierLienEmail();
    expect(etat().phase, PhaseDeConnexion.detailsBoutique);
  });

  test("un compte cree a moitie reprend a l'etape C sans impasse", () async {
    stockage.emailsExistants.add("reprise@boutique.sn");
    stockage.emailVerifie = true;

    await controleur().commencerInscriptionEmail(
      email: "reprise@boutique.sn",
      motDePasse: "secret123",
      confirmation: "secret123",
    );

    expect(etat().phase, PhaseDeConnexion.detailsBoutique);
    expect(etat().messageDErreur, isNull);
  });

  test("codes secrets differents refuses a l'etape C", () async {
    stockage.reponseGoogle = const IdentiteCloud(
      uid: "g-nouveau",
      email: "awa@gmail.com",
      nomAffiche: "Awa",
    );
    await controleur().connecterParGoogle(nomDeBoutique: "", nomDuGerant: "", pin: "");

    await controleur().finaliserInscription(
      nomDeBoutique: "Chez Awa",
      nomDuGerant: "Awa",
      pin: "4827",
      confirmationPin: "4829",
    );

    expect(etat().phase, PhaseDeConnexion.detailsBoutique);
    expect(etat().messageDErreur, contains("pas identiques"));
  });
}
