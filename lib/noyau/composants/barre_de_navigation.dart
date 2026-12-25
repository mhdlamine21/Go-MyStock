import "package:flutter/material.dart";

import "package:go_mystock/noyau/composants/icone_go_mystock.dart";
import "package:go_mystock/noyau/navigation/destination_principale.dart";
import "package:go_mystock/noyau/theme/classe_de_largeur.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";

// barre basse des smartphones : 5 onglets, la vente au centre en bouton orange surelevé
// sous 360 dp les etiquettes disparaissent, elles restent dites au lecteur d'ecran
class BarreDeNavigation extends StatelessWidget {
  const BarreDeNavigation({
    super.key,
    required this.destinationActive,
    required this.surSelection,
    required this.classe,
    this.nombreDAlertes = 0,
  });

  final DestinationPrincipale destinationActive;
  final ValueChanged<DestinationPrincipale> surSelection;
  final ClasseDeLargeur classe;
  final int nombreDAlertes;

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    return Material(
      color: jetons.surface,
      child: SafeArea(
        top: false,
        child: Container(
          height: HAUTEUR_BARRE_NAVIGATION,
          decoration: BoxDecoration(border: Border(top: BorderSide(color: jetons.bordure))),
          child: Row(
            children: [
              for (final destination in DestinationPrincipale.values)
                Expanded(child: _Onglet(destination: destination, barre: this)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Onglet extends StatelessWidget {
  const _Onglet({required this.destination, required this.barre});

  final DestinationPrincipale destination;
  final BarreDeNavigation barre;

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    final estActif = destination == barre.destinationActive;
    var couleur = jetons.texteDoux;
    if (estActif) {
      couleur = jetons.primaireTexte;
    }
    final aEtiquette = barre.classe.aEtiquettesDeNavigation;
    Widget icone = IconeGoMyStock(destination.icone, couleur: couleur);
    if (destination.estLaVente) {
      icone = Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(color: jetons.primaire, shape: BoxShape.circle),
        child: Center(child: IconeGoMyStock(destination.icone, couleur: jetons.surPrimaire)),
      );
    }
    if (destination == DestinationPrincipale.alertes && barre.nombreDAlertes > 0) {
      icone = Badge(label: Text("${barre.nombreDAlertes}"), child: icone);
    }
    return Tooltip(
      message: destination.libelle,
      child: Semantics(
        button: true,
        selected: estActif,
        label: destination.libelle,
        excludeSemantics: true,
        child: InkResponse(
          onTap: () => barre.surSelection(destination),
          radius: CIBLE_MINIMUM,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: CIBLE_MINIMUM, minWidth: CIBLE_MINIMUM),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                icone,
                if (aEtiquette)
                  Text(
                    destination.libelle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: JetonsTypographie.legende.copyWith(color: couleur),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
