import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/noyau/composants/surveillant_d_inactivite.dart";
import "package:go_mystock/noyau/injection/delai_d_inactivite.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/securite/session_de_travail.dart";
import "package:go_mystock/noyau/temps/horloge.dart";

const session = SessionDeTravail(
  utilisateurId: "u1",
  nomAffiche: "Awa",
  role: Role.gerant,
  boutiqueId: "boutique-1",
  emplacementId: "emplacement-1",
);

void main() {
  late HorlogeFixe horloge;

  setUp(() {
    horloge = HorlogeFixe(DateTime.utc(2026, 10, 22, 8));
  });

  Future<ProviderContainer> afficher(WidgetTester testeur) async {
    await testeur.pumpWidget(
      ProviderScope(
        overrides: [fournisseurHorloge.overrideWithValue(horloge)],
        child: const MaterialApp(
          home: SurveillantDInactivite(
            child: Scaffold(body: Center(child: Text("contenu"))),
          ),
        ),
      ),
    );
    final conteneur = ProviderScope.containerOf(
      testeur.element(find.byType(SurveillantDInactivite)),
    );
    conteneur.read(fournisseurSession.notifier).ouvrir(session);
    await testeur.pump();
    return conteneur;
  }

  testWidgets("verrouille la session apres le delai sans toucher", (testeur) async {
    final conteneur = await afficher(testeur);
    horloge.avancer(const Duration(minutes: 6));
    await testeur.pump(const Duration(seconds: 10));
    expect(conteneur.read(fournisseurSession), isNull);
    await testeur.pumpWidget(const SizedBox());
  });

  testWidgets("ne verrouille pas avant le delai", (testeur) async {
    final conteneur = await afficher(testeur);
    horloge.avancer(const Duration(minutes: 3));
    await testeur.pump(const Duration(seconds: 10));
    expect(conteneur.read(fournisseurSession), isNotNull);
    await testeur.pumpWidget(const SizedBox());
  });

  testWidgets("un toucher repart d'un delai complet", (testeur) async {
    final conteneur = await afficher(testeur);
    horloge.avancer(const Duration(minutes: 4));
    await testeur.tap(find.text("contenu"));
    horloge.avancer(const Duration(minutes: 4));
    await testeur.pump(const Duration(seconds: 10));
    expect(conteneur.read(fournisseurSession), isNotNull);

    horloge.avancer(const Duration(minutes: 2));
    await testeur.pump(const Duration(seconds: 10));
    expect(conteneur.read(fournisseurSession), isNull);
    await testeur.pumpWidget(const SizedBox());
  });

  testWidgets("sans session ouverte, rien ne se passe", (testeur) async {
    await testeur.pumpWidget(
      ProviderScope(
        overrides: [fournisseurHorloge.overrideWithValue(horloge)],
        child: const MaterialApp(
          home: SurveillantDInactivite(child: Scaffold(body: Text("contenu"))),
        ),
      ),
    );
    horloge.avancer(const Duration(hours: 1));
    await testeur.pump(const Duration(seconds: 10));
    expect(find.text("contenu"), findsOneWidget);
    await testeur.pumpWidget(const SizedBox());
  });

  testWidgets("une nouvelle connexion repart d'un delai complet", (testeur) async {
    final conteneur = await afficher(testeur);
    conteneur.read(fournisseurSession.notifier).fermer();
    horloge.avancer(const Duration(minutes: 30));
    conteneur.read(fournisseurSession.notifier).ouvrir(session);
    await testeur.pump(const Duration(seconds: 10));
    expect(conteneur.read(fournisseurSession), isNotNull);
    await testeur.pumpWidget(const SizedBox());
  });

  testWidgets("le delai de la boutique remplace le delai par defaut", (testeur) async {
    final conteneur = await afficher(testeur);
    conteneur.read(fournisseurDelaiDInactivite.notifier).definir(const Duration(minutes: 15));
    horloge.avancer(const Duration(minutes: 10));
    await testeur.pump(const Duration(seconds: 10));
    expect(conteneur.read(fournisseurSession), isNotNull);

    horloge.avancer(const Duration(minutes: 6));
    await testeur.pump(const Duration(seconds: 10));
    expect(conteneur.read(fournisseurSession), isNull);
    await testeur.pumpWidget(const SizedBox());
  });

  testWidgets("un delai court verrouille plus tot", (testeur) async {
    final conteneur = await afficher(testeur);
    conteneur.read(fournisseurDelaiDInactivite.notifier).definir(const Duration(minutes: 2));
    horloge.avancer(const Duration(minutes: 3));
    await testeur.pump(const Duration(seconds: 10));
    expect(conteneur.read(fournisseurSession), isNull);
    await testeur.pumpWidget(const SizedBox());
  });
}
