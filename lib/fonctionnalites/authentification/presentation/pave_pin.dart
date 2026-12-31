import "package:flutter/material.dart";

import "package:go_mystock/noyau/composants/icone_go_mystock.dart";
import "package:go_mystock/noyau/composants/nom_icone.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";

// points de saisie : le code n'apparait jamais en clair
class PointsDuPin extends StatelessWidget {
  const PointsDuPin({super.key, required this.nombreSaisi, this.nombreMinimum = 4});

  final int nombreSaisi;
  final int nombreMinimum;

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    final total = nombreSaisi;
    return Semantics(
      label: "$nombreSaisi chiffres saisis",
      excludeSemantics: true,
      child: SizedBox(
        height: 16,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < total; i++)
              Container(
                width: 16,
                height: 16,
                margin: const EdgeInsets.symmetric(horizontal: ESPACE_8),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _couleurDuPoint(jetons.primaire, jetons.surface3, i < nombreSaisi),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Color _couleurDuPoint(Color rempli, Color vide, bool estRempli) {
    if (estRempli) {
      return rempli;
    }
    return vide;
  }
}

// clavier numerique : touches de 48 dp au minimum, qui se reduisent sous 300 dp de large
class PavePin extends StatelessWidget {
  const PavePin({
    super.key,
    required this.surChiffre,
    required this.surEffacement,
    required this.surValidation,
    this.estDesactive = false,
  });

  final ValueChanged<String> surChiffre;
  final VoidCallback surEffacement;
  final VoidCallback surValidation;
  final bool estDesactive;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, contraintes) {
        final largeurUtile = contraintes.maxWidth - 2 * ESPACE_12;
        final cote = (largeurUtile / 3).clamp(CIBLE_MINIMUM, 76.0).toDouble();
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _rangee(["1", "2", "3"], cote),
            _rangee(["4", "5", "6"], cote),
            _rangee(["7", "8", "9"], cote),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _toucheDAction(cote, "Effacer", NomIcone.flecheGauche, surEffacement),
                _toucheChiffre("0", cote),
                _toucheDAction(cote, "Valider", NomIcone.valider, surValidation),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _rangee(List<String> chiffres, double cote) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [for (final chiffre in chiffres) _toucheChiffre(chiffre, cote)],
    );
  }

  Widget _toucheChiffre(String chiffre, double cote) {
    return Padding(
      padding: const EdgeInsets.all(ESPACE_4),
      child: SizedBox(
        width: cote - 2 * ESPACE_4,
        height: cote - 2 * ESPACE_4,
        child: Semantics(
          button: true,
          label: chiffre,
          excludeSemantics: true,
          child: OutlinedButton(
            onPressed: _actionOuNull(() => surChiffre(chiffre)),
            style: OutlinedButton.styleFrom(padding: EdgeInsets.zero, shape: const CircleBorder()),
            child: Text(chiffre, style: JetonsTypographie.titre2),
          ),
        ),
      ),
    );
  }

  Widget _toucheDAction(double cote, String libelle, NomIcone icone, VoidCallback action) {
    return Padding(
      padding: const EdgeInsets.all(ESPACE_4),
      child: SizedBox(
        width: cote - 2 * ESPACE_4,
        height: cote - 2 * ESPACE_4,
        child: Builder(
          builder: (context) {
            return IconButton(
              tooltip: libelle,
              onPressed: _actionOuNull(action),
              icon: IconeGoMyStock(icone, taille: 28, couleur: context.jetons.texte),
            );
          },
        ),
      ),
    );
  }

  VoidCallback? _actionOuNull(VoidCallback action) {
    if (estDesactive) {
      return null;
    }
    return action;
  }
}
