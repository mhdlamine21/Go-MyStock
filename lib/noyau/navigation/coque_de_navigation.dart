import "package:flutter/material.dart";

import "package:go_mystock/noyau/composants/barre_de_navigation.dart";
import "package:go_mystock/noyau/composants/icone_go_mystock.dart";
import "package:go_mystock/noyau/navigation/destination_principale.dart";
import "package:go_mystock/noyau/theme/classe_de_largeur.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";

// coque commune : barre basse sous 600 dp, rail lateral au-dela, rail etendu des 840 dp
// le contenu est centre et borne a 1200 dp pour rester lisible sur tablette
class CoqueDeNavigation extends StatelessWidget {
  const CoqueDeNavigation({
    super.key,
    required this.destinationActive,
    required this.surSelection,
    required this.contenu,
    this.nombreDAlertes = 0,
  });

  final DestinationPrincipale destinationActive;
  final ValueChanged<DestinationPrincipale> surSelection;
  final Widget contenu;
  final int nombreDAlertes;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, contraintes) {
        final classe = ClasseDeLargeur.depuisLargeur(contraintes.maxWidth);
        final corps = Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: LARGEUR_CONTENU_MAXIMUM),
            child: contenu,
          ),
        );
        if (classe.aRailLateral) {
          return Scaffold(
            body: Row(
              children: [
                _rail(context, classe),
                Expanded(child: corps),
              ],
            ),
          );
        }
        return Scaffold(
          body: SafeArea(bottom: false, child: corps),
          bottomNavigationBar: BarreDeNavigation(
            destinationActive: destinationActive,
            surSelection: surSelection,
            classe: classe,
            nombreDAlertes: nombreDAlertes,
          ),
        );
      },
    );
  }

  Widget _rail(BuildContext context, ClasseDeLargeur classe) {
    final jetons = context.jetons;
    final destinations = DestinationPrincipale.values;
    NavigationRailLabelType? typeDEtiquette = NavigationRailLabelType.all;
    if (classe.aRailEtendu) {
      typeDEtiquette = null;
    }
    return NavigationRail(
      backgroundColor: jetons.surface,
      extended: classe.aRailEtendu,
      minWidth: LARGEUR_RAIL,
      minExtendedWidth: LARGEUR_RAIL_ETENDU,
      labelType: typeDEtiquette,
      selectedIndex: destinations.indexOf(destinationActive),
      onDestinationSelected: (indice) => surSelection(destinations[indice]),
      destinations: [
        for (final destination in destinations)
          NavigationRailDestination(
            icon: IconeGoMyStock(destination.icone, couleur: jetons.texteDoux),
            selectedIcon: IconeGoMyStock(destination.icone, couleur: jetons.primaireTexte),
            label: Text(destination.libelle),
          ),
      ],
    );
  }
}
