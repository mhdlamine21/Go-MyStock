import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/cloture/domaine/entites/jour_de_cloture.dart";
import "package:go_mystock/fonctionnalites/rapports/domaine/entites/periode_de_rapport.dart";

@immutable
final class EtatDeLHistoriqueDesClotures {
  const EtatDeLHistoriqueDesClotures({
    this.periode = PeriodeDeRapport.trenteJours,
    this.historique = const HistoriqueDesClotures(jours: []),
    this.estEnChargement = true,
    this.messageDErreur,
  });

  final PeriodeDeRapport periode;
  final HistoriqueDesClotures historique;
  final bool estEnChargement;
  final String? messageDErreur;

  EtatDeLHistoriqueDesClotures copier({
    PeriodeDeRapport? periode,
    HistoriqueDesClotures? historique,
    bool? estEnChargement,
    String? messageDErreur,
    bool effacerErreur = false,
  }) {
    var erreur = messageDErreur ?? this.messageDErreur;
    if (effacerErreur) {
      erreur = messageDErreur;
    }
    return EtatDeLHistoriqueDesClotures(
      periode: periode ?? this.periode,
      historique: historique ?? this.historique,
      estEnChargement: estEnChargement ?? this.estEnChargement,
      messageDErreur: erreur,
    );
  }
}
