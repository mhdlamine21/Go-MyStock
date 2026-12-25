import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/scan/presentation/ecran_de_scan.dart";

// rend le code lu, ou null si la personne revient en arrière
// les tests remplacent ce fournisseur : aucune caméra n'est nécessaire
typedef ScannerDeCodeBarres = Future<String?> Function(BuildContext contexte);

Future<String?> scannerAvecLaCamera(BuildContext contexte) {
  return Navigator.of(contexte).push<String>(
    MaterialPageRoute<String>(builder: (_) => const EcranDeScan()),
  );
}

final fournisseurScanner = Provider<ScannerDeCodeBarres>((ref) {
  return scannerAvecLaCamera;
});
