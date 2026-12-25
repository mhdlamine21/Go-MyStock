import "package:drift/drift.dart";

import "package:go_mystock/noyau/donnees/tables/tables_boutique.dart";
import "package:go_mystock/noyau/securite/role.dart";

@DataClassName("LigneUtilisateur")
@TableIndex(name: "idx_utilisateurs_boutique", columns: {#boutiqueId, #estActif})
class Utilisateurs extends Table {
  TextColumn get id => text()();
  TextColumn get boutiqueId => text().references(Boutiques, #id)();
  TextColumn get nom => text()();
  TextColumn get role => textEnum<Role>()();
  BoolColumn get estActif => boolean().withDefault(const Constant(true))();
  DateTimeColumn get creeLe => dateTime()();

  // version du compte pour la regle de la modification la plus recente entre telephones
  DateTimeColumn get modifieLe => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};

  // contrainte explicite : drift_dev 2.31 ignore .references() avec Dart 3.13 / analyzer 10
  @override
  List<String> get customConstraints => const [
    "FOREIGN KEY (boutique_id) REFERENCES boutiques (id)",
  ];
}

// propre a l'appareil : cette table n'est jamais envoyee au serveur
@DataClassName("LigneCredentiel")
class CredentielsLocaux extends Table {
  TextColumn get utilisateurId => text().references(Utilisateurs, #id)();
  TextColumn get sel => text()();
  TextColumn get empreinte => text()();
  IntColumn get iterations => integer()();
  IntColumn get echecsConsecutifs => integer().withDefault(const Constant(0))();
  DateTimeColumn get verrouilleJusqua => dateTime().nullable()();
  DateTimeColumn get modifieLe => dateTime()();

  @override
  Set<Column> get primaryKey => {utilisateurId};

  // contrainte explicite : drift_dev 2.31 ignore .references() avec Dart 3.13 / analyzer 10
  @override
  List<String> get customConstraints => const [
    "FOREIGN KEY (utilisateur_id) REFERENCES utilisateurs (id)",
  ];
}
