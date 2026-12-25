import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/identite_serveur.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";

class _IdentiteConnectee implements IdentiteServeur {
  @override
  bool get estConnecte => true;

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

void main() {
  test("la synchro est desactivee sans session, meme avec un compte connecte", () {
    final conteneur = ProviderContainer(
      overrides: [fournisseurIdentiteServeur.overrideWithValue(_IdentiteConnectee())],
    );
    addTearDown(conteneur.dispose);
    expect(conteneur.read(fournisseurSynchroActivee), isFalse);
  });

  test("l'identite absente n'est jamais connectee", () {
    const identite = IdentiteAbsente();
    expect(identite.estConnecte, isFalse);
  });

  test("l'identite absente refuse toute connexion", () {
    const identite = IdentiteAbsente();
    expect(identite.connecterEnAnonyme, throwsA(isA<IdentiteIndisponible>()));
  });
}
