import "package:drift/drift.dart";

@DataClassName("LigneBoutique")
class Boutiques extends Table {
  TextColumn get id => text()();
  TextColumn get nom => text().withLength(min: 1, max: 120)();
  DateTimeColumn get creeLe => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

// une boutique a au moins un emplacement, d'autres arriveront avec le multi-depot
@DataClassName("LigneEmplacement")
class Emplacements extends Table {
  TextColumn get id => text()();
  TextColumn get boutiqueId => text().references(Boutiques, #id)();
  TextColumn get nom => text().withLength(min: 1, max: 120)();

  @override
  Set<Column> get primaryKey => {id};
}
