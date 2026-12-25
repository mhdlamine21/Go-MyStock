import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/cloture/domaine/entites/cloture_de_caisse.dart";
import "package:go_mystock/noyau/types/montant.dart";

// un jour, avec la cloture retenue (la plus recente) et celles qu'elle a remplacees
@immutable
final class JourDeCloture {
  const JourDeCloture({
    required this.retenue,
    required this.nombreDeClotures,
    required this.clotureParNom,
  });

  final ClotureDeCaisse retenue;
  final int nombreDeClotures;
  final String clotureParNom;

  bool get aEteRefaite => nombreDeClotures > 1;
}

@immutable
final class HistoriqueDesClotures {
  const HistoriqueDesClotures({required this.jours});

  // les jours les plus recents d'abord
  final List<JourDeCloture> jours;

  bool get estVide => jours.isEmpty;

  Montant get ecartTotal {
    var total = Montant.zero;
    for (final jour in jours) {
      total = total + jour.retenue.ecart;
    }
    return total;
  }

  int get nombreDeJoursAvecEcart {
    return jours.where((jour) => !jour.retenue.estJuste).length;
  }
}
