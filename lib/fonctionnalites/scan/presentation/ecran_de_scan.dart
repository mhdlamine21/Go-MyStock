import "package:flutter/material.dart";
import "package:mobile_scanner/mobile_scanner.dart";

import "package:go_mystock/fonctionnalites/scan/domaine/services/normalisateur_de_code_barres.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";

// ouvre la caméra et rend le premier code lu avec Navigator.pop
// si la caméra est refusée ou absente, on explique et on laisse la saisie au clavier
class EcranDeScan extends StatefulWidget {
  const EcranDeScan({super.key});

  @override
  State<EcranDeScan> createState() => _EtatEcranDeScan();
}

class _EtatEcranDeScan extends State<EcranDeScan> {
  final MobileScannerController _camera = MobileScannerController(
    formats: const [
      BarcodeFormat.ean13,
      BarcodeFormat.ean8,
      BarcodeFormat.upcA,
      BarcodeFormat.upcE,
      BarcodeFormat.code128,
      BarcodeFormat.code39,
      BarcodeFormat.qrCode,
    ],
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _estTermine = false;

  @override
  void dispose() {
    _camera.dispose();
    super.dispose();
  }

  void _surDetection(BarcodeCapture capture) {
    if (_estTermine) {
      return;
    }
    for (final code in capture.barcodes) {
      final propre = NormalisateurDeCodeBarres.nettoyer(code.rawValue);
      if (propre != null) {
        _estTermine = true;
        Navigator.of(context).pop(propre);
        return;
      }
    }
  }

  Widget _messageDErreur(BuildContext context, MobileScannerException erreur) {
    final jetons = context.jetons;
    var message = "La caméra n'est pas disponible. Saisissez le code au clavier.";
    if (erreur.errorCode == MobileScannerErrorCode.permissionDenied) {
      message = "L'accès à la caméra est refusé. Autorisez-le dans les réglages du téléphone, "
          "ou saisissez le code au clavier.";
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(ESPACE_24),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: JetonsTypographie.corps.copyWith(color: jetons.texte),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    return Scaffold(
      appBar: AppBar(
        title: const Text("Scanner un code-barres"),
        actions: [
          IconButton(
            tooltip: "Lampe",
            onPressed: _camera.toggleTorch,
            icon: const Icon(Icons.flashlight_on_outlined),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _camera,
            onDetect: _surDetection,
            errorBuilder: (context, erreur, _) => _messageDErreur(context, erreur),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              width: double.infinity,
              color: jetons.surface,
              padding: const EdgeInsets.all(ESPACE_16),
              child: SafeArea(
                top: false,
                child: Text(
                  "Placez le code-barres dans le cadre.",
                  textAlign: TextAlign.center,
                  style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
