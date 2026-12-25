import "package:drift/drift.dart";

import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/operation_en_attente.dart";

@DataClassName("LigneOperation")
@TableIndex(name: "idx_operations_statut", columns: {#statut, #creeLe})
class OperationsEnAttente extends Table {
  // identifiant d'idempotence genere sur l'appareil
  TextColumn get id => text()();
  TextColumn get typeDOperation => textEnum<TypeDOperation>()();
  TextColumn get chargeJson => text()();
  TextColumn get statut => textEnum<StatutOperation>()();
  IntColumn get tentatives => integer().withDefault(const Constant(0))();
  TextColumn get derniereErreur => text().nullable()();
  DateTimeColumn get creeLe => dateTime()();
  DateTimeColumn get prochainEssaiLe => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

// jusqu'ou le telephone a lu chaque ressource du serveur, une ligne par boutique et ressource
@DataClassName("LigneCurseur")
class CurseursDeSynchro extends Table {
  TextColumn get boutiqueId => text()();
  TextColumn get ressource => text()();

  // date iso de reception serveur du dernier document lu
  TextColumn get curseur => text()();

  @override
  Set<Column> get primaryKey => {boutiqueId, ressource};
}
