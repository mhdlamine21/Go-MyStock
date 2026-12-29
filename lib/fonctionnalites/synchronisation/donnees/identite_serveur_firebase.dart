import "package:firebase_auth/firebase_auth.dart";

import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/identite_serveur.dart";

class IdentiteServeurFirebase implements IdentiteServeur {
  IdentiteServeurFirebase(this._auth);

  final FirebaseAuth _auth;

  @override
  bool get estConnecte => _auth.currentUser != null;

  @override
  Stream<bool> get changements {
    return _auth.authStateChanges().map((utilisateur) => utilisateur != null);
  }

  @override
  Future<void> connecterLeGerant({
    required String courriel,
    required String motDePasse,
    required bool estNouveauCompte,
  }) async {
    try {
      if (estNouveauCompte) {
        await _auth.createUserWithEmailAndPassword(email: courriel, password: motDePasse);
        return;
      }
      await _auth.signInWithEmailAndPassword(email: courriel, password: motDePasse);
    } on FirebaseAuthException catch (erreur) {
      throw IdentiteIndisponible(erreur.code);
    }
  }

  @override
  Future<void> connecterEnAnonyme() async {
    try {
      await _auth.signInAnonymously();
    } on FirebaseAuthException catch (erreur) {
      throw IdentiteIndisponible(erreur.code);
    }
  }

  @override
  Future<void> deconnecter() {
    return _auth.signOut();
  }
}
