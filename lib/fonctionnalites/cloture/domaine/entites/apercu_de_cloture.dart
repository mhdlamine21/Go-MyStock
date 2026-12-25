import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/rapports/domaine/entites/rapport.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";
import "package:go_mystock/noyau/types/montant.dart";

// ce que la caisse devrait contenir d'apres les ventes validees du jour
@immutable
final class ApercuDeCloture {
  const ApercuDeCloture({
    required this.jour,
    required this.nombreDeVentes,
    required this.totalDesVentes,
    required this.parMode,
    required this.especesDesVentes,
    required this.nombreAnnulees,
    required this.totalAnnule,
  });

  final DateCalendaire jour;
  final int nombreDeVentes;
  final Montant totalDesVentes;
  final List<VentesParMode> parMode;

  // part des ventes payee en especes : seule celle-ci se compte dans le tiroir
  final Montant especesDesVentes;
  final int nombreAnnulees;
  final Montant totalAnnule;

  Montant especesAttendues(Montant fondDeCaisse) => fondDeCaisse + especesDesVentes;
}
