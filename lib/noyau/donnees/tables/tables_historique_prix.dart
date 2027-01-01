import "package:drift/drift.dart";

import "package:go_mystock/noyau/donnees/tables/tables_catalogue.dart";

// une ligne par changement de prix, jamais modifiee ni effacee
@DataClassName("LigneHistoriquePrix")
class HistoriquePrix extends Table {
  TextColumn get id => text()();
  TextColumn get declinaisonId => text().references(Declinaisons, #id)();
  IntColumn get ancienPrix => integer()();
  IntColumn get nouveauPrix => integer()();
  TextColumn get modifiePar => text().nullable()();
  DateTimeColumn get modifieLe => dateTime()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => const [
    "FOREIGN KEY (declinaison_id) REFERENCES declinaisons (id)",
  ];
}
