import "package:meta/meta.dart";

import "package:go_mystock/noyau/types/date_calendaire.dart";
import "package:go_mystock/noyau/types/quantite.dart";

// le prix d'achat n'est jamais porte par le lot : il vit dans le cout du lot, protege
@immutable
final class Lot {
  const Lot({
    required this.id,
    required this.declinaisonId,
    required this.numeroDeLot,
    required this.dateDeReception,
    this.datePeremption,
  });

  final String id;
  final String declinaisonId;
  final String numeroDeLot;
  final DateTime dateDeReception;
  final DateCalendaire? datePeremption;

  bool get aUneDatePeremption => datePeremption != null;

  // un produit reste vendable jusqu'au jour de sa date inclus
  bool estExpire(DateCalendaire aujourdhui) {
    final date = datePeremption;
    if (date == null) {
      return false;
    }
    return date.estAvant(aujourdhui);
  }
}

@immutable
final class LotDisponible {
  const LotDisponible({required this.lot, required this.stock});

  final Lot lot;
  final Quantite stock;
}
