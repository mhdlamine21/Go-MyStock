import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/rapports/domaine/entites/periode_de_rapport.dart";
import "package:go_mystock/fonctionnalites/rapports/domaine/entites/rapport.dart";

@immutable
final class EtatDeRapports {
  const EtatDeRapports({
    this.periode = PeriodeDeRapport.septJours,
    this.rapport,
    this.estEnChargement = true,
    this.messageDErreur,
  });

  final PeriodeDeRapport periode;
  final RapportDeBoutique? rapport;
  final bool estEnChargement;
  final String? messageDErreur;

  EtatDeRapports copier({
    PeriodeDeRapport? periode,
    RapportDeBoutique? rapport,
    bool? estEnChargement,
    String? messageDErreur,
    bool effacerErreur = false,
  }) {
    var erreur = messageDErreur ?? this.messageDErreur;
    if (effacerErreur) {
      erreur = messageDErreur;
    }
    return EtatDeRapports(
      periode: periode ?? this.periode,
      rapport: rapport ?? this.rapport,
      estEnChargement: estEnChargement ?? this.estEnChargement,
      messageDErreur: erreur,
    );
  }
}
