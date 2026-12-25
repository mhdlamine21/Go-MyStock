import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/scan/presentation/bouton_de_scan.dart";
import "package:go_mystock/fonctionnalites/scan/presentation/fournisseur_de_scan.dart";
import "package:go_mystock/noyau/theme/theme_go_mystock.dart";

Future<void> afficher(
  WidgetTester testeur, {
  required Future<String?> Function(BuildContext) scanner,
  required void Function(String) surCode,
}) async {
  await testeur.pumpWidget(
    ProviderScope(
      overrides: [fournisseurScanner.overrideWithValue(scanner)],
      child: MaterialApp(
        theme: ThemeGoMyStock.clair,
        home: Scaffold(body: BoutonDeScan(surCode: surCode)),
      ),
    ),
  );
}

void main() {
  group("BoutonDeScan", () {
    testWidgets("rend le code lu a l'ecran appelant", (testeur) async {
      final codes = <String>[];
      await afficher(testeur, scanner: (_) async => "6110012345", surCode: codes.add);
      await testeur.tap(find.byType(IconButton));
      await testeur.pump();
      expect(codes, ["6110012345"]);
    });

    testWidgets("ne fait rien quand la personne revient en arriere", (testeur) async {
      final codes = <String>[];
      await afficher(testeur, scanner: (_) async => null, surCode: codes.add);
      await testeur.tap(find.byType(IconButton));
      await testeur.pump();
      expect(codes, isEmpty);
    });
  });
}
