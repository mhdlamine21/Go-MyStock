import "package:flutter/material.dart";

import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";

// avatar d'initiales : la teinte est deduite du nom, donc stable d'un ecran a l'autre
class AvatarUtilisateur extends StatelessWidget {
  const AvatarUtilisateur({super.key, required this.nom, this.taille = 40});

  final String nom;
  final double taille;

  static String initiales(String nom) {
    final mots = nom.trim().split(RegExp(r"\s+")).where((mot) => mot.isNotEmpty).toList();
    if (mots.isEmpty) {
      return "?";
    }
    if (mots.length == 1) {
      return mots.first.substring(0, 1).toUpperCase();
    }
    return (mots.first.substring(0, 1) + mots.last.substring(0, 1)).toUpperCase();
  }

  static int indiceDeTeinte(String nom, int nombreDeTeintes) {
    var somme = 0;
    for (final unite in nom.codeUnits) {
      somme += unite;
    }
    return somme % nombreDeTeintes;
  }

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    final fonds = [
      jetons.primaireDoux,
      jetons.succesDoux,
      jetons.infoDoux,
      jetons.avertissementDoux,
    ];
    final textes = [jetons.primaireTexte, jetons.succes, jetons.info, jetons.avertissement];
    final indice = indiceDeTeinte(nom, fonds.length);
    return Semantics(
      label: "Avatar de $nom",
      excludeSemantics: true,
      child: Container(
        width: taille,
        height: taille,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: fonds[indice], shape: BoxShape.circle),
        child: Text(
          initiales(nom),
          style: JetonsTypographie.legende.copyWith(color: textes[indice]),
        ),
      ),
    );
  }
}
