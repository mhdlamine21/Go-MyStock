import "package:drift/drift.dart";

import "package:go_mystock/fonctionnalites/ventes/domaine/entites/mode_de_paiement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente.dart";
import "package:go_mystock/noyau/donnees/tables/tables_boutique.dart";

@DataClassName("LigneVente")
@TableIndex(name: "idx_ventes_boutique_date", columns: {#boutiqueId, #creeLe})
class Ventes extends Table {
  TextColumn get id => text()();
  TextColumn get boutiqueId => text().references(Boutiques, #id)();
  TextColumn get emplacementId => text()();
  TextColumn get utilisateurId => text()();
  DateTimeColumn get creeLe => dateTime()();

  // francs cfa entiers, prix ttc
  IntColumn get sousTotal => integer()();
  IntColumn get remiseMontant => integer()();
  IntColumn get remisePourcentage => integer().nullable()();
  IntColumn get total => integer()();
  // argent reellement garde en caisse (plafonne au total apres monnaie rendue)
  IntColumn get montantRecu => integer().nullable()();
  TextColumn get modeDePaiement => textEnum<ModeDePaiement>()();
  TextColumn get clientNom => text().nullable()();
  TextColumn get statut => textEnum<StatutDeVente>()();
  TextColumn get derogationMotif => text().nullable()();
  TextColumn get remiseApprouveePar => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  // contrainte explicite : drift_dev 2.31 ignore .references() avec Dart 3.13 / analyzer 10
  @override
  List<String> get customConstraints => const [
    "FOREIGN KEY (boutique_id) REFERENCES boutiques (id)",
  ];
}

@DataClassName("LigneDeVenteLocale")
@TableIndex(name: "idx_lignes_de_vente_vente", columns: {#venteId})
class LignesDeVente extends Table {
  TextColumn get id => text()();
  TextColumn get venteId => text().references(Ventes, #id)();
  // pas de cle etrangere : le journal recu d'un autre telephone peut arriver avant son produit
  TextColumn get declinaisonId => text()();
  TextColumn get libelle => text()();

  // unites de base : pieces ou grammes
  IntColumn get quantite => integer()();
  IntColumn get prixUnitaire => integer()();
  IntColumn get prixSouhaite => integer().nullable()();
  IntColumn get diviseurDePrix => integer().withDefault(const Constant(1))();
  IntColumn get totalLigne => integer()();
  // montant deja regle sur cette ligne (egal a totalLigne si comptant)
  IntColumn get montantPaye => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  // contrainte explicite : drift_dev 2.31 ignore .references() avec Dart 3.13 / analyzer 10
  @override
  List<String> get customConstraints => const [
    "FOREIGN KEY (vente_id) REFERENCES ventes (id)",
  ];
}
