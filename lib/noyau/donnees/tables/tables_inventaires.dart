import "package:drift/drift.dart";

import "package:go_mystock/fonctionnalites/inventaire/domaine/entites/inventaire_programme.dart";
import "package:go_mystock/noyau/donnees/tables/tables_boutique.dart";

@DataClassName("LignePlanningDInventaire")
@TableIndex(name: "idx_plannings_inventaire_boutique", columns: {#boutiqueId})
class PlanningsDInventaire extends Table {
  TextColumn get id => text()();
  TextColumn get boutiqueId => text().references(Boutiques, #id)();
  TextColumn get titre => text()();
  TextColumn get frequence => textEnum<FrequenceDInventaire>()();
  TextColumn get assigneA => text().nullable()();
  DateTimeColumn get prochaineEcheance => dateTime()();
  BoolColumn get actif => boolean().withDefault(const Constant(true))();
  TextColumn get creePar => text().nullable()();
  DateTimeColumn get creeLe => dateTime()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => const [
    "FOREIGN KEY (boutique_id) REFERENCES boutiques (id)",
  ];
}

@DataClassName("LigneSessionDInventaire")
@TableIndex(name: "idx_sessions_inventaire_boutique", columns: {#boutiqueId})
class SessionsDInventaire extends Table {
  TextColumn get id => text()();
  TextColumn get boutiqueId => text().references(Boutiques, #id)();
  TextColumn get planningId => text().nullable()();
  TextColumn get utilisateurId => text()();
  DateTimeColumn get creeLe => dateTime()();
  DateTimeColumn get valideLe => dateTime().nullable()();
  TextColumn get validePar => text().nullable()();
  TextColumn get statut => textEnum<StatutDInventaire>()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => const [
    "FOREIGN KEY (boutique_id) REFERENCES boutiques (id)",
  ];
}

@DataClassName("LigneVerificationDInventaire")
@TableIndex(name: "idx_lignes_inventaire_session", columns: {#sessionId})
class LignesDInventaire extends Table {
  TextColumn get id => text()();
  TextColumn get sessionId => text().references(SessionsDInventaire, #id)();
  TextColumn get declinaisonId => text()();
  TextColumn get lotId => text()();
  IntColumn get attendu => integer()();
  IntColumn get trouve => integer()();
  BoolColumn get conforme => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => const [
    "FOREIGN KEY (session_id) REFERENCES sessions_d_inventaire (id)",
  ];
}
