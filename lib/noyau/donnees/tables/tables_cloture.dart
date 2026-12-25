import "package:drift/drift.dart";

import "package:go_mystock/noyau/donnees/tables/tables_boutique.dart";

// une ligne par cloture : plusieurs le meme jour restent lisibles, la plus recente fait foi
@DataClassName("LigneCloture")
@TableIndex(name: "idx_clotures_boutique_jour", columns: {#boutiqueId, #jour})
class Clotures extends Table {
  TextColumn get id => text()();
  TextColumn get boutiqueId => text().references(Boutiques, #id)();
  TextColumn get emplacementId => text()();
  TextColumn get utilisateurId => text()();

  // jour local au format AAAA-MM-JJ
  TextColumn get jour => text()();
  IntColumn get nombreDeVentes => integer()();

  // francs cfa entiers
  IntColumn get totalDesVentes => integer()();
  IntColumn get fondDeCaisse => integer()();
  IntColumn get especesAttendues => integer()();
  IntColumn get especesComptees => integer()();
  DateTimeColumn get creeLe => dateTime()();
  TextColumn get note => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  // contrainte explicite : drift_dev 2.31 ignore .references() avec Dart 3.13 / analyzer 10
  @override
  List<String> get customConstraints => const [
    "FOREIGN KEY (boutique_id) REFERENCES boutiques (id)",
  ];
}
