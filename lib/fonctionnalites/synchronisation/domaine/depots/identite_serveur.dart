// le compte firebase de l'appareil : il porte le role maximal de l'appareil cote serveur
// l'utilisateur local (code a quatre chiffres) reste connu de l'appareil seulement
abstract interface class IdentiteServeur {
  bool get estConnecte;

  // emet a chaque connexion ou deconnexion, pour que la synchro s'active toute seule
  Stream<bool> get changements;

  // le gerant utilise un vrai compte : une connexion anonyme ne peut pas ouvrir de boutique
  Future<void> connecterLeGerant({
    required String courriel,
    required String motDePasse,
    required bool estNouveauCompte,
  });

  // les autres telephones rejoignent la boutique avec un code, sans compte personnel
  Future<void> connecterEnAnonyme();

  Future<void> deconnecter();
}

class IdentiteIndisponible implements Exception {
  const IdentiteIndisponible(this.message);

  final String message;

  @override
  String toString() => "IdentiteIndisponible: $message";
}

// tant que firebase n'est pas pret : aucune connexion possible, la synchro reste desactivee
final class IdentiteAbsente implements IdentiteServeur {
  const IdentiteAbsente();

  @override
  bool get estConnecte => false;

  @override
  Stream<bool> get changements => const Stream<bool>.empty();

  @override
  Future<void> connecterLeGerant({
    required String courriel,
    required String motDePasse,
    required bool estNouveauCompte,
  }) {
    throw const IdentiteIndisponible("firebase n'est pas configure");
  }

  @override
  Future<void> connecterEnAnonyme() {
    throw const IdentiteIndisponible("firebase n'est pas configure");
  }

  @override
  Future<void> deconnecter() async {}
}
