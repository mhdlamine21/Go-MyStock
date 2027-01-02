import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/scan/presentation/fournisseur_de_scan.dart";
import "package:go_mystock/noyau/composants/icone_go_mystock.dart";
import "package:go_mystock/noyau/composants/nom_icone.dart";
import "package:go_mystock/noyau/securite/garde_verrouillage.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";

// bouton d'icône à poser en fin de champ : ouvre la caméra puis rend le code lu
class BoutonDeScan extends ConsumerWidget {
  const BoutonDeScan({super.key, required this.surCode});

  final void Function(String code) surCode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return IconButton(
      tooltip: "Scanner un code-barres",
      onPressed: () async {
        final code = await GardeVerrouillage.executer(
          () => ref.read(fournisseurScanner)(context),
        );
        if (code == null) {
          return;
        }
        surCode(code);
      },
      icon: IconeGoMyStock(NomIcone.scanner, couleur: context.jetons.texteDoux),
    );
  }
}
