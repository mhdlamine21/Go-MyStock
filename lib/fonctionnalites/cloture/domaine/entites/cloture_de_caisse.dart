import "package:meta/meta.dart";

import "package:go_mystock/noyau/types/date_calendaire.dart";
import "package:go_mystock/noyau/types/montant.dart";

// la photo d'une cloture : ce qui etait attendu, ce qui a ete compte, l'ecart
@immutable
final class ClotureDeCaisse {
  const ClotureDeCaisse({
    required this.id,
    required this.boutiqueId,
    required this.emplacementId,
    required this.utilisateurId,
    required this.jour,
    required this.nombreDeVentes,
    required this.totalDesVentes,
    required this.fondDeCaisse,
    required this.especesAttendues,
    required this.especesComptees,
    required this.creeLe,
    this.note,
  });

  final String id;
  final String boutiqueId;
  final String emplacementId;
  final String utilisateurId;
  final DateCalendaire jour;
  final int nombreDeVentes;
  final Montant totalDesVentes;
  final Montant fondDeCaisse;
  final Montant especesAttendues;
  final Montant especesComptees;
  final DateTime creeLe;
  final String? note;

  // negatif : il manque de l'argent, positif : il y en a trop
  Montant get ecart => especesComptees - especesAttendues;

  bool get estJuste => ecart.francs == 0;
}
