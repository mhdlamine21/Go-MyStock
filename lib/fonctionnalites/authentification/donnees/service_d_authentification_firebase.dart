import "package:cloud_firestore/cloud_firestore.dart";
import "package:firebase_auth/firebase_auth.dart";
import "package:firebase_core/firebase_core.dart";
import "package:flutter/foundation.dart";
import "package:google_sign_in/google_sign_in.dart";

import "package:go_mystock/fonctionnalites/authentification/domaine/depots/service_d_authentification_cloud.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/erreurs_d_authentification.dart";
import "package:go_mystock/noyau/securite/garde_verrouillage.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/types/erreur_metier.dart";
import "package:go_mystock/noyau/types/resultat.dart";

final class IdentiteCloud {
  const IdentiteCloud({
    required this.uid,
    required this.email,
    required this.nomAffiche,
    this.emailVerifie = false,
  });

  final String uid;
  final String email;
  final String nomAffiche;
  final bool emailVerifie;
}

// contrat bas niveau permettant de tester la logique metier (WriteBatch, seconde app, erreurs)
abstract interface class StockageAuthentificationCloud {
  IdentiteCloud? get identiteActuelle;
  Future<IdentiteCloud> creerUtilisateurPrincipal({
    required String email,
    required String motDePasse,
  });
  Future<IdentiteCloud> connecterUtilisateurPrincipal({
    required String email,
    required String motDePasse,
  });
  Future<void> envoyerEmailDeVerification();
  Future<bool> rechargerEtVerifierEmail();
  Future<IdentiteCloud?> connecterAvecGoogle();
  Future<IdentiteCloud> creerUtilisateurSecondaire({
    required String email,
    required String motDePasse,
  });
  Future<void> creerBoutiqueEtCompteAtomiquement({
    required String boutiqueId,
    required String nomDeBoutique,
    required CompteCloud compteGerant,
  });
  Future<void> creerCompteMembre({required CompteCloud compte});
  Future<CompteCloud?> lireCompte(String uid);
  Future<void> deconnecter();
}

class _StockageAuthentificationFirebase implements StockageAuthentificationCloud {
  _StockageAuthentificationFirebase({
    required FirebaseAuth auth,
    required FirebaseFirestore firestore,
    GoogleSignIn? googleSignIn,
  }) : _auth = auth,
       _firestore = firestore,
       _googleSignIn = googleSignIn ?? GoogleSignIn();

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final GoogleSignIn _googleSignIn;

  static const String _NOM_APP_SECONDAIRE = "creation-compte-membre";

  @override
  IdentiteCloud? get identiteActuelle {
    final utilisateur = _auth.currentUser;
    if (utilisateur == null) {
      return null;
    }
    return _versIdentite(utilisateur);
  }

  @override
  Future<IdentiteCloud> creerUtilisateurPrincipal({
    required String email,
    required String motDePasse,
  }) async {
    final resultat = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: motDePasse,
    );
    final utilisateur = resultat.user;
    if (utilisateur == null) {
      throw StateError("utilisateur non cree");
    }
    return _versIdentite(utilisateur);
  }

  @override
  Future<IdentiteCloud> connecterUtilisateurPrincipal({
    required String email,
    required String motDePasse,
  }) async {
    final resultat = await _auth.signInWithEmailAndPassword(
      email: email,
      password: motDePasse,
    );
    final utilisateur = resultat.user;
    if (utilisateur == null) {
      throw StateError("utilisateur introuvable");
    }
    return _versIdentite(utilisateur);
  }

  @override
  Future<void> envoyerEmailDeVerification() async {
    final utilisateur = _auth.currentUser;
    if (utilisateur == null) {
      throw StateError("aucun utilisateur connecte");
    }
    await _auth.setLanguageCode("fr");
    await utilisateur.sendEmailVerification();
  }

  @override
  Future<bool> rechargerEtVerifierEmail() async {
    final utilisateur = _auth.currentUser;
    if (utilisateur == null) {
      return false;
    }
    await utilisateur.reload();
    return _auth.currentUser?.emailVerified ?? false;
  }

  @override
  Future<IdentiteCloud?> connecterAvecGoogle() async {
    if (kIsWeb) {
      final fournisseur = GoogleAuthProvider();
      final resultat = await _auth.signInWithPopup(fournisseur);
      final utilisateur = resultat.user;
      if (utilisateur == null) {
        return null;
      }
      return _versIdentite(utilisateur);
    }

    final compteGoogle = await GardeVerrouillage.executer(() => _googleSignIn.signIn());
    if (compteGoogle == null) {
      return null;
    }
    final authGoogle = await compteGoogle.authentication;
    final identifiants = GoogleAuthProvider.credential(
      accessToken: authGoogle.accessToken,
      idToken: authGoogle.idToken,
    );
    final resultat = await _auth.signInWithCredential(identifiants);
    final utilisateur = resultat.user;
    if (utilisateur == null) {
      return null;
    }
    return _versIdentite(utilisateur);
  }

  // une seconde instance FirebaseApp evite de deconnecter le gerant quand il cree un vendeur
  @override
  Future<IdentiteCloud> creerUtilisateurSecondaire({
    required String email,
    required String motDePasse,
  }) async {
    FirebaseApp? appSecondaire;
    try {
      appSecondaire = await Firebase.initializeApp(
        name: _NOM_APP_SECONDAIRE,
        options: _auth.app.options,
      );
      final authSecondaire = FirebaseAuth.instanceFor(app: appSecondaire);
      final resultat = await authSecondaire.createUserWithEmailAndPassword(
        email: email,
        password: motDePasse,
      );
      await authSecondaire.signOut();
      return _versIdentite(resultat.user!);
    } finally {
      if (appSecondaire != null) {
        await appSecondaire.delete();
      }
    }
  }

  // exige par firestore.rules (regles-comptes) : boutique et compte gerant crees ensemble
  @override
  Future<void> creerBoutiqueEtCompteAtomiquement({
    required String boutiqueId,
    required String nomDeBoutique,
    required CompteCloud compteGerant,
  }) async {
    final horodatage = DateTime.now().toUtc().toIso8601String();
    final lot = _firestore.batch();
    final refBoutique = _firestore.collection("boutiques").doc(boutiqueId);
    final refCompte = _firestore.collection("comptes").doc(compteGerant.uid);

    lot.set(refBoutique, {
      "id": boutiqueId,
      "nom": nomDeBoutique,
      "proprietaireUid": compteGerant.uid,
      "creeLe": horodatage,
    });
    lot.set(refCompte, {
      "uid": compteGerant.uid,
      "email": compteGerant.email,
      "boutiqueId": boutiqueId,
      "nom": compteGerant.nom,
      "role": Role.gerant.name,
      "estActif": true,
      "creeLe": horodatage,
    });
    await lot.commit();
  }

  @override
  Future<void> creerCompteMembre({required CompteCloud compte}) async {
    await _firestore.collection("comptes").doc(compte.uid).set({
      "uid": compte.uid,
      "email": compte.email,
      "boutiqueId": compte.boutiqueId,
      "nom": compte.nom,
      "role": compte.role.name,
      "estActif": compte.estActif,
      "creeLe": DateTime.now().toUtc().toIso8601String(),
    });
  }

  @override
  Future<CompteCloud?> lireCompte(String uid) async {
    final document = await _firestore.collection("comptes").doc(uid).get();
    final donnees = document.data();
    if (donnees == null) {
      return null;
    }
    final roleBrut = donnees["role"] as String?;
    final role = _lireRole(roleBrut);
    final boutiqueId = donnees["boutiqueId"] as String?;
    if (role == null || boutiqueId == null || boutiqueId.isEmpty) {
      return null;
    }
    return CompteCloud(
      uid: uid,
      email: (donnees["email"] as String?) ?? "",
      boutiqueId: boutiqueId,
      nom: (donnees["nom"] as String?) ?? "",
      role: role,
      estActif: (donnees["estActif"] as bool?) ?? false,
    );
  }

  @override
  Future<void> deconnecter() async {
    if (!kIsWeb) {
      try {
        await _googleSignIn.signOut();
      } on Object {
        // une erreur google sign out ne doit jamais bloquer la deconnexion firebase
      }
    }
    await _auth.signOut();
  }

  static IdentiteCloud _versIdentite(User utilisateur) {
    return IdentiteCloud(
      uid: utilisateur.uid,
      email: utilisateur.email ?? "",
      nomAffiche: utilisateur.displayName ?? "",
      emailVerifie: utilisateur.emailVerified,
    );
  }

  static Role? _lireRole(String? valeur) {
    for (final role in Role.values) {
      if (role.name == valeur) {
        return role;
      }
    }
    return null;
  }
}

class ServiceDAuthentificationFirebase implements ServiceDAuthentificationCloud {
  ServiceDAuthentificationFirebase(this._stockage);

  factory ServiceDAuthentificationFirebase.firebase({
    required FirebaseAuth auth,
    required FirebaseFirestore firestore,
  }) {
    return ServiceDAuthentificationFirebase(
      _StockageAuthentificationFirebase(auth: auth, firestore: firestore),
    );
  }

  final StockageAuthentificationCloud _stockage;

  @override
  Future<CompteCloud?> compteActuel() async {
    final identite = _stockage.identiteActuelle;
    if (identite == null) {
      return null;
    }
    try {
      return await _stockage.lireCompte(identite.uid);
    } on FirebaseException {
      return null;
    }
  }

  @override
  Future<Resultat<CompteCloud>> inscrireGerant({
    required String email,
    required String motDePasse,
    required String boutiqueId,
    required String nomDeBoutique,
    required String nomDuGerant,
  }) async {
    final emailPropre = email.trim();
    if (!_estEmailValide(emailPropre)) {
      return const Echec<CompteCloud>(EmailInvalide());
    }
    if (motDePasse.length < 6) {
      return const Echec<CompteCloud>(MotDePasseTropFaible());
    }
    try {
      final identite = await _stockage.creerUtilisateurPrincipal(
        email: emailPropre,
        motDePasse: motDePasse,
      );
      final compte = CompteCloud(
        uid: identite.uid,
        email: identite.email,
        boutiqueId: boutiqueId,
        nom: nomDuGerant.trim(),
        role: Role.gerant,
        estActif: true,
      );
      await _stockage.creerBoutiqueEtCompteAtomiquement(
        boutiqueId: boutiqueId,
        nomDeBoutique: nomDeBoutique.trim(),
        compteGerant: compte,
      );
      return Succes<CompteCloud>(compte);
    } on FirebaseException catch (erreur) {
      return Echec<CompteCloud>(_interpreterErreur(erreur));
    }
  }

  @override
  Future<Resultat<ResultatPreparationEmail>> preparerInscriptionEmail({
    required String email,
    required String motDePasse,
  }) async {
    final emailPropre = email.trim();
    if (!_estEmailValide(emailPropre)) {
      return const Echec<ResultatPreparationEmail>(EmailInvalide());
    }
    if (motDePasse.length < 6) {
      return const Echec<ResultatPreparationEmail>(MotDePasseTropFaible());
    }
    try {
      final identite = await _stockage.creerUtilisateurPrincipal(
        email: emailPropre,
        motDePasse: motDePasse,
      );
      await _stockage.envoyerEmailDeVerification();
      return Succes<ResultatPreparationEmail>(
        VerificationEmailRequise(uid: identite.uid, email: identite.email),
      );
    } on FirebaseException catch (erreur) {
      if (erreur.code == "email-already-in-use") {
        return _reprendreInscriptionEmail(emailPropre, motDePasse);
      }
      return Echec<ResultatPreparationEmail>(_interpreterErreur(erreur));
    } on Object {
      return const Echec<ResultatPreparationEmail>(
        ErreurAuthentificationCloud("Impossible de créer le compte. Vérifiez Internet et réessayez."),
      );
    }
  }

  // si l'adresse existe deja, on essaie de reprendre un compte cree a moitie
  Future<Resultat<ResultatPreparationEmail>> _reprendreInscriptionEmail(
    String email,
    String motDePasse,
  ) async {
    try {
      final identite = await _stockage.connecterUtilisateurPrincipal(
        email: email,
        motDePasse: motDePasse,
      );
      final compte = await _stockage.lireCompte(identite.uid);
      if (compte != null) {
        if (!compte.estActif) {
          return const Echec<ResultatPreparationEmail>(CompteCloudDesactive());
        }
        return Succes<ResultatPreparationEmail>(CompteEmailExistant(compte));
      }
      final verifie = await _stockage.rechargerEtVerifierEmail();
      if (!verifie) {
        await _stockage.envoyerEmailDeVerification();
        return Succes<ResultatPreparationEmail>(
          VerificationEmailRequise(uid: identite.uid, email: identite.email),
        );
      }
      return Succes<ResultatPreparationEmail>(
        EmailPretPourBoutique(
          uid: identite.uid,
          email: identite.email,
          nomAffiche: identite.nomAffiche,
        ),
      );
    } on FirebaseException catch (erreur) {
      if (erreur.code == "wrong-password" ||
          erreur.code == "invalid-credential" ||
          erreur.code == "user-not-found") {
        return const Echec<ResultatPreparationEmail>(EmailDejaUtilise());
      }
      return Echec<ResultatPreparationEmail>(_interpreterErreur(erreur));
    } on Object {
      return const Echec<ResultatPreparationEmail>(
        ErreurAuthentificationCloud("Impossible de reprendre l'inscription. Réessayez."),
      );
    }
  }

  @override
  Future<Resultat<bool>> verifierEmailActuel() async {
    try {
      final verifie = await _stockage.rechargerEtVerifierEmail();
      return Succes<bool>(verifie);
    } on FirebaseException catch (erreur) {
      return Echec<bool>(_interpreterErreur(erreur));
    } on Object {
      return const Echec<bool>(
        ErreurAuthentificationCloud("Impossible de vérifier votre e-mail. Réessayez."),
      );
    }
  }

  @override
  Future<Resultat<void>> renvoyerEmailDeVerification() async {
    try {
      await _stockage.envoyerEmailDeVerification();
      return const Succes<void>(null);
    } on FirebaseException catch (erreur) {
      return Echec<void>(_interpreterErreur(erreur));
    } on Object {
      return const Echec<void>(
        ErreurAuthentificationCloud("Impossible de renvoyer le lien. Réessayez."),
      );
    }
  }

  @override
  Future<Resultat<CompteCloud>> connecterParEmail({
    required String email,
    required String motDePasse,
  }) async {
    final emailPropre = email.trim();
    if (!_estEmailValide(emailPropre)) {
      return const Echec<CompteCloud>(EmailInvalide());
    }
    try {
      final identite = await _stockage.connecterUtilisateurPrincipal(
        email: emailPropre,
        motDePasse: motDePasse,
      );
      final compte = await _stockage.lireCompte(identite.uid);
      if (compte == null) {
        return const Echec<CompteCloud>(CompteCloudIntrouvable());
      }
      if (!compte.estActif) {
        return const Echec<CompteCloud>(CompteCloudDesactive());
      }
      return Succes<CompteCloud>(compte);
    } on FirebaseException catch (erreur) {
      return Echec<CompteCloud>(_interpreterErreur(erreur));
    }
  }

  @override
  Future<Resultat<ResultatConnexionGoogle>> connecterParGoogle() async {
    try {
      final identite = await _stockage.connecterAvecGoogle();
      if (identite == null) {
        return const Succes<ResultatConnexionGoogle>(ConnexionGoogleAnnulee());
      }
      final compte = await _stockage.lireCompte(identite.uid);
      if (compte == null) {
        return Succes<ResultatConnexionGoogle>(
          PremierAccesGoogle(
            uid: identite.uid,
            email: identite.email,
            nomAffiche: identite.nomAffiche,
          ),
        );
      }
      if (!compte.estActif) {
        return const Echec<ResultatConnexionGoogle>(CompteCloudDesactive());
      }
      return Succes<ResultatConnexionGoogle>(ConnexionGoogleReussie(compte));
    } on FirebaseException catch (erreur) {
      return Echec<ResultatConnexionGoogle>(_interpreterErreur(erreur));
    } on Object catch (erreur) {
      debugPrint("echec google : $erreur");
      return Echec<ResultatConnexionGoogle>(
        ErreurAuthentificationCloud("La connexion Google a échoué. Utilisez votre e-mail."),
      );
    }
  }

  @override
  Future<Resultat<CompteCloud>> finaliserInscriptionGoogle({
    required String uid,
    required String email,
    required String boutiqueId,
    required String nomDeBoutique,
    required String nomDuGerant,
  }) async {
    try {
      final compte = CompteCloud(
        uid: uid,
        email: email.trim(),
        boutiqueId: boutiqueId,
        nom: nomDuGerant.trim(),
        role: Role.gerant,
        estActif: true,
      );
      await _stockage.creerBoutiqueEtCompteAtomiquement(
        boutiqueId: boutiqueId,
        nomDeBoutique: nomDeBoutique.trim(),
        compteGerant: compte,
      );
      return Succes<CompteCloud>(compte);
    } on FirebaseException catch (erreur) {
      return Echec<CompteCloud>(_interpreterErreur(erreur));
    }
  }

  @override
  Future<Resultat<CompteCloud>> creerCompteMembre({
    required String email,
    required String motDePasse,
    required String boutiqueId,
    required String nom,
    required Role role,
  }) async {
    final emailPropre = email.trim();
    if (!_estEmailValide(emailPropre)) {
      return const Echec<CompteCloud>(EmailInvalide());
    }
    if (motDePasse.length < 6) {
      return const Echec<CompteCloud>(MotDePasseTropFaible());
    }
    try {
      final identite = await _stockage.creerUtilisateurSecondaire(
        email: emailPropre,
        motDePasse: motDePasse,
      );
      final compte = CompteCloud(
        uid: identite.uid,
        email: identite.email,
        boutiqueId: boutiqueId,
        nom: nom.trim(),
        role: role,
        estActif: true,
      );
      await _stockage.creerCompteMembre(compte: compte);
      return Succes<CompteCloud>(compte);
    } on FirebaseException catch (erreur) {
      return Echec<CompteCloud>(_interpreterErreur(erreur));
    }
  }

  @override
  Future<void> deconnecter() async {
    await _stockage.deconnecter();
  }

  static bool _estEmailValide(String email) {
    return email.contains("@") && email.contains(".") && !email.contains(" ");
  }

  static ErreurMetier _interpreterErreur(FirebaseException erreur) {
    switch (erreur.code) {
      case "invalid-email":
        return const EmailInvalide();
      case "weak-password":
        return const MotDePasseTropFaible();
      case "email-already-in-use":
        return const EmailDejaUtilise();
      case "wrong-password":
      case "user-not-found":
      case "invalid-credential":
        return const IdentifiantsCloudIncorrects();
      case "user-disabled":
        return const CompteCloudDesactive();
      case "network-request-failed":
      case "unavailable":
      case "deadline-exceeded":
        return const ReseauAuthIndisponible();
      case "too-many-requests":
        return const TropDeTentativesCloud();
      default:
        return ErreurAuthentificationCloud(
          erreur.message ?? "erreur d'authentification (${erreur.code})",
        );
    }
  }
}
