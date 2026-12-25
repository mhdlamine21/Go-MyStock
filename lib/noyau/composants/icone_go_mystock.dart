import "package:flutter/material.dart";
import "package:flutter_svg/flutter_svg.dart";

import "package:go_mystock/noyau/composants/nom_icone.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";

// la couleur vient du theme : un seul fichier svg sert au clair et au sombre
// une icone seule porte toujours un libelle pour le lecteur d'ecran, ou est ignoree si decorative
class IconeGoMyStock extends StatelessWidget {
  const IconeGoMyStock(
    this.nom, {
    super.key,
    this.taille = TAILLE_ICONE,
    this.couleur,
    this.libelleAccessible,
  });

  final NomIcone nom;
  final double taille;
  final Color? couleur;

  // null : l'icone est decorative, un texte voisin dit deja la meme chose
  final String? libelleAccessible;

  @override
  Widget build(BuildContext context) {
    final teinteParDefaut = Theme.of(context).colorScheme.onSurface;
    final teinte = couleur ?? IconTheme.of(context).color ?? teinteParDefaut;
    final icone = SvgPicture.asset(
      nom.chemin,
      width: taille,
      height: taille,
      colorFilter: ColorFilter.mode(teinte, BlendMode.srcIn),
    );
    final libelle = libelleAccessible;
    if (libelle == null) {
      return ExcludeSemantics(child: icone);
    }
    return Semantics(label: libelle, image: true, excludeSemantics: true, child: icone);
  }
}
