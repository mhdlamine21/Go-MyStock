import "package:flutter/material.dart";

import "package:go_mystock/noyau/composants/icone_go_mystock.dart";
import "package:go_mystock/noyau/composants/nom_icone.dart";
import "package:go_mystock/noyau/theme/classe_de_largeur.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";

// chemin unique du logo : des que logo.png est ajoute dans ressources/images/, il remplace le visuel d'attente
const String CHEMIN_LOGO_APPLICATION = "ressources/images/logo.png";

// page de chargement responsive, compatible theme clair et sombre, accessible
class EcranDeChargement extends StatefulWidget {
  const EcranDeChargement({
    super.key,
    this.message = "Préparation de votre boutique...",
  });

  final String message;

  @override
  State<EcranDeChargement> createState() => _EtatEcranDeChargement();
}

class _EtatEcranDeChargement extends State<EcranDeChargement>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controleur = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 550),
  );
  late final Animation<double> _opacite = CurvedAnimation(
    parent: _controleur,
    curve: Curves.easeOutCubic,
  );
  late final Animation<double> _echelle = Tween<double>(
    begin: 0.92,
    end: 1.0,
  ).animate(CurvedAnimation(parent: _controleur, curve: Curves.easeOutBack));

  @override
  void initState() {
    super.initState();
    _controleur.forward();
  }

  @override
  void dispose() {
    _controleur.dispose();
    super.dispose();
  }

  double _tailleLogoPour(ClasseDeLargeur classe) {
    switch (classe) {
      case ClasseDeLargeur.tresCompact:
        return 80;
      case ClasseDeLargeur.compact:
        return 104;
      case ClasseDeLargeur.moyen:
        return 124;
      case ClasseDeLargeur.etendu:
        return 140;
    }
  }

  double _largeurBarrePour(ClasseDeLargeur classe) {
    switch (classe) {
      case ClasseDeLargeur.tresCompact:
        return 160;
      case ClasseDeLargeur.compact:
        return 200;
      case ClasseDeLargeur.moyen:
        return 240;
      case ClasseDeLargeur.etendu:
        return 260;
    }
  }

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    final sansAnimation = MediaQuery.disableAnimationsOf(context);
    final estSombre = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: jetons.fond,
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.3),
            radius: 1.15,
            colors: [
              jetons.primaireDoux.withValues(alpha: estSombre ? 0.35 : 0.65),
              jetons.fond,
            ],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, contraintes) {
              final classe = ClasseDeLargeur.depuisLargeur(contraintes.maxWidth);
              final marge = classe.margeEcran;
              final tailleLogo = _tailleLogoPour(classe);
              final largeurBarre = _largeurBarrePour(classe);
              final hauteurReduite = contraintes.maxHeight < 460;

              final contenuPrincipal = Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _BlocLogo(
                    taille: tailleLogo,
                    jetons: jetons,
                    estSombre: estSombre,
                  ),
                  SizedBox(height: hauteurReduite ? ESPACE_16 : ESPACE_24),
                  Text(
                    "Go MyStock",
                    textAlign: TextAlign.center,
                    style: (classe == ClasseDeLargeur.tresCompact
                            ? JetonsTypographie.titre1
                            : JetonsTypographie.affichage)
                        .copyWith(color: jetons.texte, letterSpacing: -0.5),
                  ),
                  const SizedBox(height: ESPACE_8),
                  Text(
                    "Gestion de stock et ventes",
                    textAlign: TextAlign.center,
                    style: JetonsTypographie.corpsPetit.copyWith(
                      color: jetons.texteDoux,
                    ),
                  ),
                  SizedBox(height: hauteurReduite ? ESPACE_20 : ESPACE_40),
                  Semantics(
                    label: widget.message,
                    liveRegion: true,
                    child: SizedBox(
                      width: largeurBarre,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(RAYON_PILULE),
                        child: LinearProgressIndicator(
                          minHeight: 4,
                          backgroundColor: jetons.surface3,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            jetons.primaire,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: ESPACE_12),
                  Text(
                    widget.message,
                    textAlign: TextAlign.center,
                    style: JetonsTypographie.legende.copyWith(
                      color: jetons.texteDoux,
                    ),
                  ),
                ],
              );

              final blocAnime = sansAnimation
                  ? contenuPrincipal
                  : FadeTransition(
                      opacity: _opacite,
                      child: ScaleTransition(
                        scale: _echelle,
                        child: contenuPrincipal,
                      ),
                    );

              return SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: marge,
                  vertical: hauteurReduite ? ESPACE_16 : ESPACE_24,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: (contraintes.maxHeight -
                            (hauteurReduite ? ESPACE_32 : ESPACE_48))
                        .clamp(0, double.infinity),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const SizedBox(height: ESPACE_8),
                      Center(child: blocAnime),
                      Padding(
                        padding: EdgeInsets.only(
                          top: hauteurReduite ? ESPACE_16 : ESPACE_32,
                        ),
                        child: _PastilleHorsLigne(jetons: jetons),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _BlocLogo extends StatelessWidget {
  const _BlocLogo({
    required this.taille,
    required this.jetons,
    required this.estSombre,
  });

  final double taille;
  final JetonsCouleurs jetons;
  final bool estSombre;

  @override
  Widget build(BuildContext context) {
    final rayon = taille * 0.26;
    return Semantics(
      label: "Logo Go MyStock",
      image: true,
      child: Container(
        width: taille,
        height: taille,
        decoration: BoxDecoration(
          color: jetons.surface,
          borderRadius: BorderRadius.circular(rayon),
          border: Border.all(
            color: jetons.primaire.withValues(alpha: estSombre ? 0.35 : 0.2),
            width: 1.5,
          ),
          boxShadow: estSombre
              ? null
              : [
                  BoxShadow(
                    color: jetons.primaire.withValues(alpha: 0.14),
                    blurRadius: 28,
                    offset: const Offset(0, 12),
                  ),
                ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(rayon - 1.5),
          child: Image.asset(
            CHEMIN_LOGO_APPLICATION,
            fit: BoxFit.cover,
            // visuel de secours propre tant que ressources/images/logo.png n'est pas fourni
            errorBuilder: (context, erreur, trace) {
              return Container(
                color: jetons.primaireDoux,
                alignment: Alignment.center,
                child: IconeGoMyStock(
                  NomIcone.boutique,
                  taille: taille * 0.48,
                  couleur: jetons.primaireTexte,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PastilleHorsLigne extends StatelessWidget {
  const _PastilleHorsLigne({required this.jetons});

  final JetonsCouleurs jetons;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: ESPACE_12,
        vertical: ESPACE_8,
      ),
      decoration: BoxDecoration(
        color: jetons.surface.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(RAYON_PILULE),
        border: Border.all(color: jetons.bordure),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconeGoMyStock(
            NomIcone.sauvegarde,
            taille: 16,
            couleur: jetons.succes,
          ),
          const SizedBox(width: ESPACE_8),
          Flexible(
            child: Text(
              "Fonctionne hors ligne",
              overflow: TextOverflow.ellipsis,
              style: JetonsTypographie.legende.copyWith(color: jetons.texteDoux),
            ),
          ),
        ],
      ),
    );
  }
}
