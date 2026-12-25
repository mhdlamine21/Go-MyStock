import "package:flutter/material.dart";

import "package:go_mystock/noyau/composants/icone_go_mystock.dart";
import "package:go_mystock/noyau/composants/nom_icone.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";

// tuile d'indicateur de l'accueil : aucune hauteur fixe, le texte peut grandir jusqu'a 200 %
// et la valeur n'est jamais tronquee, elle passe a la ligne si besoin
class TuileKpi extends StatelessWidget {
  const TuileKpi({
    super.key,
    required this.libelle,
    required this.valeur,
    required this.icone,
    this.couleurDeFond,
    this.couleurDuTexte,
  });

  final String libelle;
  final String valeur;
  final NomIcone icone;
  final Color? couleurDeFond;
  final Color? couleurDuTexte;

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    final texte = couleurDuTexte ?? jetons.texte;
    return Semantics(
      container: true,
      label: "$libelle : $valeur",
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(ESPACE_16),
        decoration: BoxDecoration(
          color: couleurDeFond ?? jetons.surface,
          borderRadius: BorderRadius.circular(RAYON_TUILE),
          border: Border.all(color: jetons.bordure),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            IconeGoMyStock(icone, taille: 20, couleur: jetons.primaireTexte),
            const SizedBox(height: ESPACE_8),
            Text(valeur, style: JetonsTypographie.chiffreKpi.copyWith(color: texte)),
            const SizedBox(height: ESPACE_4),
            Text(libelle, style: JetonsTypographie.legende.copyWith(color: jetons.texteDoux)),
          ],
        ),
      ),
    );
  }
}
