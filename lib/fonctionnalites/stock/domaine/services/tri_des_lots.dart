import "package:go_mystock/fonctionnalites/stock/domaine/entites/lot.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";

// le plus proche de l'expiration en premier ; sans expiration a la fin
List<LotDisponible> trierLotsParExpiration(List<LotDisponible> lots) {
  final tries = List<LotDisponible>.of(lots);
  tries.sort((a, b) {
    final dateA = a.lot.datePeremption;
    final dateB = b.lot.datePeremption;
    if (dateA != null && dateB != null) {
      if (dateA.estAvant(dateB)) {
        return -1;
      }
      if (dateB.estAvant(dateA)) {
        return 1;
      }
    } else if (dateA != null) {
      return -1;
    } else if (dateB != null) {
      return 1;
    }
    return a.lot.dateDeReception.compareTo(b.lot.dateDeReception);
  });
  return tries;
}

// premier lot non expire ayant encore du stock
String? identifiantLotAVendreDAbord(List<LotDisponible> lotsTries, DateCalendaire aujourdhui) {
  for (final lot in lotsTries) {
    if (lot.stock.estPositive && !lot.lot.estExpire(aujourdhui)) {
      return lot.lot.id;
    }
  }
  return null;
}
