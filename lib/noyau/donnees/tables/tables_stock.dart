import "package:drift/drift.dart";

import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/noyau/donnees/tables/tables_boutique.dart";

@DataClassName("LigneLot")
@TableIndex(name: "idx_lots_declinaison", columns: {#declinaisonId})
class Lots extends Table {
  TextColumn get id => text()();
  // pas de cle etrangere : le journal recu d'un autre telephone peut arriver avant son produit
  TextColumn get declinaisonId => text()();
  TextColumn get numeroDeLot => text()();

  // date calendaire au format AAAA-MM-JJ, sans heure
  TextColumn get datePeremption => text().nullable()();
  DateTimeColumn get dateDeReception => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

// le prix d'achat est dans une table a part : il se synchronise vers une collection protegee
@DataClassName("LigneCoutLot")
class CoutsLots extends Table {
  // pas de cle etrangere : le journal recu d'un autre telephone peut arriver avant son produit
  TextColumn get lotId => text()();

  // francs cfa entiers par unite de vente
  IntColumn get coutUnitaire => integer()();

  @override
  Set<Column> get primaryKey => {lotId};
}

// journal immuable : on ajoute des lignes, on ne modifie ni n'efface jamais
@DataClassName("LigneMouvement")
@TableIndex(name: "idx_mouvements_declinaison", columns: {#declinaisonId})
@TableIndex(name: "idx_mouvements_lot", columns: {#lotId})
@TableIndex(name: "idx_mouvements_operation", columns: {#operationId})
class MouvementsDeStock extends Table {
  TextColumn get id => text()();
  TextColumn get boutiqueId => text().references(Boutiques, #id)();
  TextColumn get emplacementId => text()();
  // pas de cle etrangere : le journal recu d'un autre telephone peut arriver avant son produit
  TextColumn get declinaisonId => text()();
  TextColumn get lotId => text().nullable()();
  TextColumn get typeDeMouvement => textEnum<TypeDeMouvement>()();

  // variation signee en unites de base
  IntColumn get variation => integer()();
  DateTimeColumn get horodatage => dateTime()();
  TextColumn get utilisateurId => text()();
  TextColumn get operationId => text()();
  TextColumn get motif => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  // contrainte explicite : drift_dev 2.31 ignore .references() avec Dart 3.13 / analyzer 10
  @override
  List<String> get customConstraints => const [
    "FOREIGN KEY (boutique_id) REFERENCES boutiques (id)",
  ];
}
