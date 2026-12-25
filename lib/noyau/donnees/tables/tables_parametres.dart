import "package:drift/drift.dart";

import "package:go_mystock/noyau/donnees/tables/tables_boutique.dart";

// propre a l'appareil : le delai de verrouillage n'est pas envoye au serveur
@DataClassName("LigneReglages")
class ReglagesDeBoutique extends Table {
  TextColumn get boutiqueId => text().references(Boutiques, #id)();
  IntColumn get delaiDInactiviteEnMinutes => integer()();
  DateTimeColumn get modifieLe => dateTime()();

  @override
  Set<Column> get primaryKey => {boutiqueId};
}
