import "package:firebase_core/firebase_core.dart";
import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/authentification/domaine/depots/service_d_authentification_cloud.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/erreurs_d_authentification.dart";
import "package:go_mystock/fonctionnalites/authentification/donnees/service_d_authentification_firebase.dart";
import "package:go_mystock/fonctionnalites/authentification/presentation/messages_de_connexion.dart";
import "package:go_mystock/noyau/securite/politique_de_permissions.dart";
import "package:go_mystock/noyau/securite/role.dart";

class _FauxStockageAuth implements StockageAuthentificationCloud {
  IdentiteCloud? sessionActive;
  IdentiteCloud? reponseGoogle;
  FirebaseException? erreurALever;
  int compteurUid = 0;

  final Map<String, Map<String, Object?>> boutiques = {};
  final Map<String, CompteCloud> comptes = {};
  final List<String> journalOperations = [];

  @override
  IdentiteCloud? get identiteActuelle => sessionActive;

  void _verifierErreur() {
    final erreur = erreurALever;
    if (erreur != null) {
      throw erreur;
    }
  }

  @override
  Future<IdentiteCloud> creerUtilisateurPrincipal({
    required String email,
    required String motDePasse,
  }) async {
    _verifierErreur();
    compteurUid += 1;
    final identite = IdentiteCloud(uid: "uid-$compteurUid", email: email, nomAffiche: "");
    sessionActive = identite;
    return identite;
  }

  @override
  Future<IdentiteCloud> connecterUtilisateurPrincipal({
    required String email,
    required String motDePasse,
  }) async {
    _verifierErreur();
    for (final compte in comptes.values) {
      if (compte.email == email) {
        final identite = IdentiteCloud(uid: compte.uid, email: compte.email, nomAffiche: compte.nom);
        sessionActive = identite;
        return identite;
      }
    }
    throw FirebaseException(plugin: "firebase_auth", code: "invalid-credential");
  }

  @override
  Future<void> envoyerEmailDeVerification() async {
    _verifierErreur();
    journalOperations.add("envoi_lien_verification");
  }

  @override
  Future<bool> rechargerEtVerifierEmail() async {
    _verifierErreur();
    return sessionActive?.emailVerifie ?? false;
  }

  @override
  Future<IdentiteCloud?> connecterAvecGoogle() async {
    _verifierErreur();
    sessionActive = reponseGoogle;
    return reponseGoogle;
  }

  @override
  Future<IdentiteCloud> creerUtilisateurSecondaire({
    required String email,
    required String motDePasse,
  }) async {
    _verifierErreur();
    compteurUid += 1;
    journalOperations.add("creation_secondaire:$email");
    // ne modifie volontairement pas sessionActive : le gerant reste connecte
    return IdentiteCloud(uid: "uid-membre-$compteurUid", email: email, nomAffiche: "");
  }

  @override
  Future<void> creerBoutiqueEtCompteAtomiquement({
    required String boutiqueId,
    required String nomDeBoutique,
    required CompteCloud compteGerant,
  }) async {
    _verifierErreur();
    boutiques[boutiqueId] = {"id": boutiqueId, "nom": nomDeBoutique};
    comptes[compteGerant.uid] = compteGerant;
    journalOperations.add("batch_boutique_et_compte:$boutiqueId:${compteGerant.uid}");
  }

  @override
  Future<void> creerCompteMembre({required CompteCloud compte}) async {
    _verifierErreur();
    comptes[compte.uid] = compte;
    journalOperations.add("creation_compte_membre:${compte.uid}:${compte.role.name}");
  }

  @override
  Future<CompteCloud?> lireCompte(String uid) async {
    _verifierErreur();
    return comptes[uid];
  }

  @override
  Future<void> deconnecter() async {
    sessionActive = null;
    journalOperations.add("deconnexion");
  }
}

void main() {
  test("inscription gerant cree la boutique et le compte ensemble (WriteBatch)", () async {
    final stockage = _FauxStockageAuth();
    final service = ServiceDAuthentificationFirebase(stockage);

    final resultat = await service.inscrireGerant(
      email: "gerant@boutique.sn",
      motDePasse: "motdepasse123",
      boutiqueId: "b-1",
      nomDeBoutique: "Boutique Ndiaye",
      nomDuGerant: "Moussa",
    );

    expect(resultat.estSucces, isTrue);
    final compte = resultat.valeurOuNull!;
    expect(compte.role, Role.gerant);
    expect(compte.boutiqueId, "b-1");
    expect(stockage.boutiques.containsKey("b-1"), isTrue);
    expect(stockage.comptes.containsKey(compte.uid), isTrue);
    expect(stockage.journalOperations, contains("batch_boutique_et_compte:b-1:${compte.uid}"));
  });

  test("le gerant cree un vendeur via une seconde app sans se deconnecter", () async {
    final stockage = _FauxStockageAuth();
    final service = ServiceDAuthentificationFirebase(stockage);

    final gerant = (await service.inscrireGerant(
      email: "gerant@boutique.sn",
      motDePasse: "motdepasse123",
      boutiqueId: "b-1",
      nomDeBoutique: "Boutique Ndiaye",
      nomDuGerant: "Moussa",
    )).valeurOuNull!;

    final vendeurResultat = await service.creerCompteMembre(
      email: "vendeur@boutique.sn",
      motDePasse: "secret123",
      boutiqueId: gerant.boutiqueId,
      nom: "Fatou",
      role: Role.vendeur,
    );

    expect(vendeurResultat.estSucces, isTrue);
    final vendeur = vendeurResultat.valeurOuNull!;
    expect(vendeur.role, Role.vendeur);
    expect(vendeur.boutiqueId, gerant.boutiqueId);
    // le gerant est toujours connecte apres creation du vendeur
    expect(stockage.sessionActive?.uid, gerant.uid);
    expect(stockage.journalOperations, contains("creation_secondaire:vendeur@boutique.sn"));
  });

  test("connexion refusee pour un compte desactive", () async {
    final stockage = _FauxStockageAuth();
    stockage.comptes["u-1"] = const CompteCloud(
      uid: "u-1",
      email: "ancien@boutique.sn",
      boutiqueId: "b-1",
      nom: "Ancien Vendeur",
      role: Role.vendeur,
      estActif: false,
    );
    final service = ServiceDAuthentificationFirebase(stockage);

    final resultat = await service.connecterParEmail(
      email: "ancien@boutique.sn",
      motDePasse: "secret123",
    );

    expect(resultat.estSucces, isFalse);
    expect(resultat.erreurOuNull, isA<CompteCloudDesactive>());
  });

  test("google sign-in gere l'annulation, le premier acces et le compte existant", () async {
    final stockage = _FauxStockageAuth();
    final service = ServiceDAuthentificationFirebase(stockage);

    stockage.reponseGoogle = null;
    final annule = await service.connecterParGoogle();
    expect(annule.valeurOuNull, isA<ConnexionGoogleAnnulee>());

    stockage.reponseGoogle = const IdentiteCloud(
      uid: "g-1",
      email: "moussa@gmail.com",
      nomAffiche: "Moussa Diop",
    );
    final premier = await service.connecterParGoogle();
    expect(premier.valeurOuNull, isA<PremierAccesGoogle>());

    final finalise = await service.finaliserInscriptionGoogle(
      uid: "g-1",
      email: "moussa@gmail.com",
      boutiqueId: "b-google",
      nomDeBoutique: "Boutique Google",
      nomDuGerant: "Moussa Diop",
    );
    expect(finalise.estSucces, isTrue);
    expect(stockage.boutiques.containsKey("b-google"), isTrue);

    final reconnecte = await service.connecterParGoogle();
    expect(reconnecte.valeurOuNull, isA<ConnexionGoogleReussie>());
  });

  test("les erreurs firebase retournent des messages clairs en francais", () async {
    final maintenant = DateTime.utc(2026, 12, 29);
    expect(
      MessagesDeConnexion.pourErreur(const EmailDejaUtilise(), maintenant: maintenant),
      contains("existe déjà"),
    );
    expect(
      MessagesDeConnexion.pourErreur(const IdentifiantsCloudIncorrects(), maintenant: maintenant),
      contains("incorrect"),
    );
    expect(
      MessagesDeConnexion.pourErreur(const ReseauAuthIndisponible(), maintenant: maintenant),
      contains("connexion internet"),
    );

    final stockage = _FauxStockageAuth()
      ..erreurALever = FirebaseException(plugin: "firebase_auth", code: "network-request-failed");
    final service = ServiceDAuthentificationFirebase(stockage);
    final resultat = await service.connecterParEmail(
      email: "test@boutique.sn",
      motDePasse: "123456",
    );
    expect(resultat.erreurOuNull, isA<ReseauAuthIndisponible>());
  });

  test("le vendeur n'a pas acces aux prix d'achat ni aux marges ni a la gestion d'equipe", () {
    expect(PolitiqueDePermissions.autorise(Role.vendeur, Permission.vendre), isTrue);
    expect(PolitiqueDePermissions.autorise(Role.vendeur, Permission.voirPrixAchat), isFalse);
    expect(PolitiqueDePermissions.autorise(Role.vendeur, Permission.voirMarges), isFalse);
    expect(PolitiqueDePermissions.autorise(Role.vendeur, Permission.gererUtilisateurs), isFalse);
    expect(PolitiqueDePermissions.autorise(Role.vendeur, Permission.annulerVente), isFalse);
    expect(PolitiqueDePermissions.autorise(Role.gerant, Permission.voirPrixAchat), isTrue);
    expect(PolitiqueDePermissions.autorise(Role.magasinier, Permission.voirPrixAchat), isTrue);
  });
}
