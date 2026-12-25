import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/bilan_de_synchro.dart";
import "package:go_mystock/fonctionnalites/tableau_de_bord/domaine/entites/tableau_de_bord.dart";

@immutable
final class EtatDAccueil {
  const EtatDAccueil({
    this.tableau,
    this.etatDeSynchro,
    this.estEnLigne = true,
    this.estEnChargement = true,
    this.messageDErreur,
  });

  final TableauDeBord? tableau;
  final EtatDeSynchro? etatDeSynchro;
  final bool estEnLigne;
  final bool estEnChargement;
  final String? messageDErreur;
}
