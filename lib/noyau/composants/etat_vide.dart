import "package:flutter/material.dart";

import "package:go_mystock/noyau/composants/icone_go_mystock.dart";
import "package:go_mystock/noyau/composants/nom_icone.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";

// un ecran vide explique pourquoi et propose la suite, jamais un blanc muet
class EtatVide extends StatelessWidget {
  const EtatVide({
    super.key,
    required this.icone,
    required this.titre,
    required this.message,
    this.libelleAction,
    this.surAction,
  });

  final NomIcone icone;
  final String titre;
  final String message;
  final String? libelleAction;
  final VoidCallback? surAction;

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    final libelle = libelleAction;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(ESPACE_24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconeGoMyStock(icone, taille: 48, couleur: jetons.texteDoux),
            const SizedBox(height: ESPACE_16),
            Text(
              titre,
              textAlign: TextAlign.center,
              style: JetonsTypographie.titre3.copyWith(color: jetons.texte),
            ),
            const SizedBox(height: ESPACE_8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
            ),
            if (libelle != null && surAction != null) ...[
              const SizedBox(height: ESPACE_16),
              OutlinedButton(onPressed: surAction, child: Text(libelle)),
            ],
          ],
        ),
      ),
    );
  }
}
