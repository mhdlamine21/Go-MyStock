import "package:drift/drift.dart";

import "package:go_mystock/fonctionnalites/credit/domaine/entites/client_credit.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/mode_de_paiement.dart";
import "package:go_mystock/noyau/donnees/tables/tables_boutique.dart";

@DataClassName("LigneClientCredit")
@TableIndex(name: "idx_clients_boutique", columns: {#boutiqueId})
class Clients extends Table {
  TextColumn get id => text()();
  TextColumn get boutiqueId => text().references(Boutiques, #id)();
  TextColumn get nom => text()();
  TextColumn get telephone => text()();
  // plafond en francs cfa entiers ; 0 = aucun credit sans approbation gerant
  IntColumn get plafondCredit => integer().withDefault(const Constant(0))();
  DateTimeColumn get creeLe => dateTime()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => const [
    "FOREIGN KEY (boutique_id) REFERENCES boutiques (id)",
  ];
}

@DataClassName("LigneDette")
@TableIndex(name: "idx_dettes_boutique_client", columns: {#boutiqueId, #clientId})
class Dettes extends Table {
  TextColumn get id => text()();
  TextColumn get boutiqueId => text().references(Boutiques, #id)();
  TextColumn get clientId => text().references(Clients, #id)();
  TextColumn get venteId => text().nullable()();
  IntColumn get montantInitial => integer()();
  DateTimeColumn get echeance => dateTime().nullable()();
  TextColumn get statut => textEnum<StatutDeDette>()();
  TextColumn get motifAnnulation => text().nullable()();
  TextColumn get annuleePar => text().nullable()();
  DateTimeColumn get creeLe => dateTime()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => const [
    "FOREIGN KEY (boutique_id) REFERENCES boutiques (id)",
    "FOREIGN KEY (client_id) REFERENCES clients (id)",
  ];
}

@DataClassName("LignePaiementDette")
@TableIndex(name: "idx_paiements_dette_dette", columns: {#detteId})
class PaiementsDette extends Table {
  TextColumn get id => text()();
  TextColumn get detteId => text().references(Dettes, #id)();
  IntColumn get montant => integer()();
  TextColumn get modeDePaiement => textEnum<ModeDePaiement>()();
  TextColumn get utilisateurId => text()();
  DateTimeColumn get creeLe => dateTime()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => const [
    "FOREIGN KEY (dette_id) REFERENCES dettes (id)",
  ];
}
