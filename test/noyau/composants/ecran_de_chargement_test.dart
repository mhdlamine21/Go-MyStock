import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/noyau/composants/ecran_de_chargement.dart";
import "package:go_mystock/noyau/theme/theme_go_mystock.dart";

void main() {
  Widget envelopper({
    required ThemeData theme,
    String message = "Préparation de votre boutique...",
  }) {
    return MaterialApp(
      theme: theme,
      home: EcranDeChargement(message: message),
    );
  }

  testWidgets("affiche la marque, le message et la pastille hors ligne", (
    testeur,
  ) async {
    await testeur.pumpWidget(
      envelopper(theme: ThemeGoMyStock.clair, message: "Chargement..."),
    );
    await testeur.pump(const Duration(milliseconds: 600));

    expect(find.text("Go MyStock"), findsOneWidget);
    expect(find.text("Gestion de stock et ventes"), findsOneWidget);
    expect(find.text("Chargement..."), findsOneWidget);
    expect(find.text("Fonctionne hors ligne"), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
  });

  for (final taille in [
    const Size(320, 568), // tres compact
    const Size(390, 844), // smartphone standard
    const Size(640, 360), // paysage court
    const Size(1024, 768), // tablette / bureau
  ]) {
    testWidgets("sans debordement a ${taille.width.toInt()}x${taille.height.toInt()}", (
      testeur,
    ) async {
      testeur.view.physicalSize = taille;
      testeur.view.devicePixelRatio = 1.0;
      addTearDown(testeur.view.resetPhysicalSize);
      addTearDown(testeur.view.resetDevicePixelRatio);

      await testeur.pumpWidget(envelopper(theme: ThemeGoMyStock.sombre));
      await testeur.pump(const Duration(milliseconds: 600));

      expect(testeur.takeException(), isNull);
      expect(find.text("Go MyStock"), findsOneWidget);
    });
  }
}
