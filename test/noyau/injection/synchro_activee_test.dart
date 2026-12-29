import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/securite/session_de_travail.dart";

void main() {
  test("la synchro est desactivee sans session, meme avec un compte firebase connecte", () {
    final conteneur = ProviderContainer(
      overrides: [fournisseurCompteServeurConnecte.overrideWithValue(true)],
    );
    addTearDown(conteneur.dispose);
    expect(conteneur.read(fournisseurSynchroActivee), isFalse);
  });

  test("la synchro est desactivee hors ligne sans compte firebase connecte", () {
    final conteneur = ProviderContainer();
    addTearDown(conteneur.dispose);
    conteneur.read(fournisseurSession.notifier).ouvrir(
      const SessionDeTravail(
        utilisateurId: "u1",
        nomAffiche: "Awa",
        role: Role.gerant,
        boutiqueId: "b1",
        emplacementId: "e1",
      ),
    );
    expect(conteneur.read(fournisseurSynchroActivee), isFalse);
  });

  test("la synchro est activee avec une session et un compte firebase connecte", () {
    final conteneur = ProviderContainer(
      overrides: [fournisseurCompteServeurConnecte.overrideWithValue(true)],
    );
    addTearDown(conteneur.dispose);
    conteneur.read(fournisseurSession.notifier).ouvrir(
      const SessionDeTravail(
        utilisateurId: "u1",
        nomAffiche: "Awa",
        role: Role.gerant,
        boutiqueId: "b1",
        emplacementId: "e1",
      ),
    );
    expect(conteneur.read(fournisseurSynchroActivee), isTrue);
  });
}
