import "package:drift/drift.dart";

import "package:go_mystock/noyau/donnees/tables/tables_boutique.dart";

// propre a l'appareil : le delai de verrouillage n'est pas envoye au serveur
@DataClassName("LigneReglages")
class ReglagesDeBoutique extends Table {
  TextColumn get boutiqueId => text().references(Boutiques, #id)();
  IntColumn get delaiDInactiviteEnMinutes => integer()();
  BoolColumn get remplirPrixAutomatiquement =>
      boolean().withDefault(const Constant(true))();
  // 0 = aucun credit sans code du gerant
  IntColumn get plafondCreditParDefaut =>
      integer().withDefault(const Constant(0))();
  BoolColumn get notificationsActivees =>
      boolean().withDefault(const Constant(true))();
  TextColumn get derniereNotificationJour => text().nullable()();
  DateTimeColumn get modifieLe => dateTime()();

  @override
  Set<Column> get primaryKey => {boutiqueId};

  // contrainte explicite : drift_dev 2.31 ignore .references() avec Dart 3.13 / analyzer 10
  @override
  List<String> get customConstraints => const [
    "FOREIGN KEY (boutique_id) REFERENCES boutiques (id)",
  ];
}
