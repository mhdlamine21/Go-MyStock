import "package:drift/drift.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/noyau/donnees/tables/tables_boutique.dart";

@DataClassName("LigneProduit")
@TableIndex(name: "idx_produits_boutique", columns: {#boutiqueId})
class Produits extends Table {
  TextColumn get id => text()();
  TextColumn get boutiqueId => text().references(Boutiques, #id)();
  TextColumn get nom => text().withLength(min: 1, max: 200)();
  TextColumn get categorie => text().nullable()();
  TextColumn get uniteDeBase => textEnum<UniteDeBase>()();
  BoolColumn get estArchive => boolean().withDefault(const Constant(false))();
  TextColumn get creePar => text().nullable()();
  TextColumn get cheminPhoto => text().nullable()();
  DateTimeColumn get creeLe => dateTime()();
  DateTimeColumn get modifieLe => dateTime()();

  @override
  Set<Column> get primaryKey => {id};

  // contrainte explicite : drift_dev 2.31 ignore .references() avec Dart 3.13 / analyzer 10
  @override
  List<String> get customConstraints => const [
    "FOREIGN KEY (boutique_id) REFERENCES boutiques (id)",
  ];
}

// un produit simple a une seule declinaison par defaut
@DataClassName("LigneDeclinaison")
@TableIndex(name: "idx_declinaisons_produit", columns: {#produitId})
@TableIndex(name: "idx_declinaisons_code_barres", columns: {#codeBarres})
class Declinaisons extends Table {
  TextColumn get id => text()();
  TextColumn get produitId => text().references(Produits, #id)();
  TextColumn get libelle => text().withLength(min: 1, max: 200)();
  TextColumn get codeBarres => text().nullable()();

  // prix de vente en francs cfa entiers, par unite de vente
  IntColumn get prixDeVente => integer()();
  IntColumn get prixMinimum => integer().nullable()();
  IntColumn get seuilDAlerte => integer().nullable()();
  BoolColumn get estParDefaut => boolean().withDefault(const Constant(false))();
  BoolColumn get estArchive => boolean().withDefault(const Constant(false))();
  DateTimeColumn get creeLe => dateTime()();
  DateTimeColumn get modifieLe => dateTime()();

  @override
  Set<Column> get primaryKey => {id};

  // contrainte explicite : drift_dev 2.31 ignore .references() avec Dart 3.13 / analyzer 10
  @override
  List<String> get customConstraints => const [
    "FOREIGN KEY (produit_id) REFERENCES produits (id)",
  ];
}
