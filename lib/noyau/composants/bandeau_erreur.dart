import "package:flutter/material.dart";

import "package:go_mystock/noyau/composants/icone_go_mystock.dart";
import "package:go_mystock/noyau/composants/nom_icone.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";

// dit ce qui s'est passe et quoi faire : « Synchronisation impossible. Vos ventes sont gardees. »
class BandeauErreur extends StatelessWidget {
  const BandeauErreur({super.key, required this.message, this.libelleAction, this.surAction});

  final String message;
  final String? libelleAction;
  final VoidCallback? surAction;

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    final libelle = libelleAction;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(ESPACE_12),
        decoration: BoxDecoration(
          color: jetons.erreurDoux,
          borderRadius: BorderRadius.circular(RAYON_CHAMP),
        ),
        child: Row(
          children: [
            IconeGoMyStock(NomIcone.erreur, couleur: jetons.erreur),
            const SizedBox(width: ESPACE_12),
            Expanded(
              child: Text(
                message,
                style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texte),
              ),
            ),
            if (libelle != null && surAction != null)
              TextButton(onPressed: surAction, child: Text(libelle)),
          ],
        ),
      ),
    );
  }
}
