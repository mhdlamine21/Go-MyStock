import "package:drift/drift.dart";

import "package:go_mystock/noyau/donnees/tables/tables_catalogue.dart";

@DataClassName("LigneReglageDeVente")
class ReglagesDeVente extends Table {
  TextColumn get declinaisonId => text().references(Declinaisons, #id)();
  TextColumn get unites => text()();
  TextColumn get unitePrix => text()();

  @override
  Set<Column> get primaryKey => {declinaisonId};

  @override
  List<String> get customConstraints => const [
    "FOREIGN KEY (declinaison_id) REFERENCES declinaisons (id)",
  ];
}
