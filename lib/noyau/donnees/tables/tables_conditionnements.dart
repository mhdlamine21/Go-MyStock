import "package:drift/drift.dart";

import "package:go_mystock/noyau/donnees/tables/tables_catalogue.dart";

// ex. "1 sac = 50 kg" (50000 g) ou "1 carton = 12 pieces" (12)
@DataClassName("LigneConditionnement")
@TableIndex(name: "idx_conditionnements_declinaison", columns: {#declinaisonId})
class Conditionnements extends Table {
  TextColumn get id => text()();
  TextColumn get declinaisonId => text().references(Declinaisons, #id)();
  TextColumn get nom => text()();
  IntColumn get quantiteEnBase => integer()();
  // prix de vente propre a cet emballage (ex. sac 50 kg != 50 x prix au kg)
  IntColumn get prixDeVente => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => const [
    "FOREIGN KEY (declinaison_id) REFERENCES declinaisons (id)",
  ];
}
