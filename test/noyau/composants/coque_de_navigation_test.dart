import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/noyau/composants/avatar_utilisateur.dart";
import "package:go_mystock/noyau/composants/barre_de_navigation.dart";
import "package:go_mystock/noyau/navigation/coque_de_navigation.dart";
import "package:go_mystock/noyau/navigation/destination_principale.dart";
import "package:go_mystock/noyau/theme/theme_go_mystock.dart";

Future<void> afficher(WidgetTester testeur, Size taille, ThemeData theme) async {
  testeur.view.physicalSize = taille;
  testeur.view.devicePixelRatio = 1;
  addTearDown(testeur.view.reset);
  await testeur.pumpWidget(
    MaterialApp(
      theme: theme,
      home: CoqueDeNavigation(
        destinationActive: DestinationPrincipale.accueil,
        surSelection: (_) {},
        contenu: const Text("contenu"),
      ),
    ),
  );
}

void main() {
  group("CoqueDeNavigation", () {
    testWidgets("barre basse sur smartphone", (testeur) async {
      await afficher(testeur, const Size(360, 800), ThemeGoMyStock.clair);
      expect(find.byType(BarreDeNavigation), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);
    });

    testWidgets("rail lateral sur tablette", (testeur) async {
      await afficher(testeur, const Size(900, 1200), ThemeGoMyStock.sombre);
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(BarreDeNavigation), findsNothing);
    });

    testWidgets("tient sans debordement a 280 dp", (testeur) async {
      await afficher(testeur, const Size(280, 600), ThemeGoMyStock.clair);
      expect(testeur.takeException(), isNull);
    });
  });

  group("AvatarUtilisateur", () {
    test("calcule les initiales", () {
      expect(AvatarUtilisateur.initiales("Awa Diop"), "AD");
      expect(AvatarUtilisateur.initiales("moussa"), "M");
      expect(AvatarUtilisateur.initiales("  "), "?");
    });

    test("la teinte est stable pour un meme nom", () {
      final premier = AvatarUtilisateur.indiceDeTeinte("Awa", 4);
      expect(AvatarUtilisateur.indiceDeTeinte("Awa", 4), premier);
    });
  });
}
