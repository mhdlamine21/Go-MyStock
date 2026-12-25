import "package:flutter/material.dart";

import "package:go_mystock/noyau/composants/icone_go_mystock.dart";
import "package:go_mystock/noyau/composants/nom_icone.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";

enum TypeDePastille { succes, avertissement, erreur, info, neutre }

// jamais la couleur seule : chaque pastille porte une icone et un texte
class PastilleStatut extends StatelessWidget {
  const PastilleStatut({
    super.key,
    required this.texte,
    required this.type,
    this.icone,
  });

  final String texte;
  final TypeDePastille type;
  final NomIcone? icone;

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    final (fond, avant) = _couleurs(jetons);
    final nomIcone = icone ?? _iconeParDefaut();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: ESPACE_12, vertical: ESPACE_4),
      decoration: BoxDecoration(
        color: fond,
        borderRadius: BorderRadius.circular(RAYON_PILULE),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconeGoMyStock(nomIcone, taille: 16, couleur: avant),
          const SizedBox(width: ESPACE_4),
          Flexible(
            child: Text(texte, style: JetonsTypographie.legende.copyWith(color: avant)),
          ),
        ],
      ),
    );
  }

  (Color, Color) _couleurs(JetonsCouleurs jetons) {
    switch (type) {
      case TypeDePastille.succes:
        return (jetons.succesDoux, jetons.succes);
      case TypeDePastille.avertissement:
        return (jetons.avertissementDoux, jetons.avertissement);
      case TypeDePastille.erreur:
        return (jetons.erreurDoux, jetons.erreur);
      case TypeDePastille.info:
        return (jetons.infoDoux, jetons.info);
      case TypeDePastille.neutre:
        return (jetons.surface2, jetons.texteDoux);
    }
  }

  NomIcone _iconeParDefaut() {
    switch (type) {
      case TypeDePastille.succes:
        return NomIcone.succes;
      case TypeDePastille.avertissement:
        return NomIcone.avertissement;
      case TypeDePastille.erreur:
        return NomIcone.erreur;
      case TypeDePastille.info:
        return NomIcone.info;
      case TypeDePastille.neutre:
        return NomIcone.info;
    }
  }
}
