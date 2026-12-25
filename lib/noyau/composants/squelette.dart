import "package:flutter/material.dart";

import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";

// bloc gris pendant un chargement : il pulse doucement, ou reste fixe si l'utilisateur a demande
// de reduire les animations
class Squelette extends StatefulWidget {
  const Squelette({super.key, this.largeur, this.hauteur = 16, this.rayon = RAYON_CHAMP});

  final double? largeur;
  final double hauteur;
  final double rayon;

  @override
  State<Squelette> createState() => _EtatSquelette();
}

class _EtatSquelette extends State<Squelette> with SingleTickerProviderStateMixin {
  late final AnimationController _controleur;

  @override
  void initState() {
    super.initState();
    _controleur = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final doitReduire = MediaQuery.of(context).disableAnimations;
    if (doitReduire) {
      _controleur.stop();
      return;
    }
    if (!_controleur.isAnimating) {
      _controleur.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controleur.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _controleur,
        builder: (context, enfant) {
          return Opacity(opacity: 0.55 + 0.45 * _controleur.value, child: enfant);
        },
        child: Container(
          width: widget.largeur,
          height: widget.hauteur,
          decoration: BoxDecoration(
            color: jetons.surface3,
            borderRadius: BorderRadius.circular(widget.rayon),
          ),
        ),
      ),
    );
  }
}
