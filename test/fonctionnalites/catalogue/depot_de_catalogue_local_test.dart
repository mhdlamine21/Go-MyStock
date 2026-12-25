import "package:drift/drift.dart" hide isNull;
import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/catalogue/donnees/depot_de_catalogue_local.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/types/montant.dart";

import "../../aide_base_en_memoire.dart";

void main() {
  late BaseLocale base;
  late DepotDeCatalogueLocal depot;
  final instant = DateTime.utc(2026, 9, 1);

  Future<void> ajouterDeclinaison(
    String id, {
    required String libelle,
    required int prix,
    String? codeBarres,
    bool estParDefaut = false,
    bool estArchive = false,
  }) async {
    await base.into(base.declinaisons).insert(
          DeclinaisonsCompanion.insert(
            id: id,
            produitId: "produit-1",
            libelle: libelle,
            prixDeVente: prix,
            creeLe: instant,
            modifieLe: instant,
            codeBarres: Value(codeBarres),
            estParDefaut: Value(estParDefaut),
            estArchive: Value(estArchive),
          ),
        );
  }

  setUp(() async {
    base = creerBaseEnMemoire();
    await preparerCatalogue(base);
    depot = DepotDeCatalogueLocal(base);
  });

  tearDown(() async {
    await base.close();
  });

  group("DepotDeCatalogueLocal", () {
    test("trouve un produit par un morceau de son nom, sans tenir compte des majuscules", () async {
      final articles = await depot.rechercher(boutiqueId: BOUTIQUE_TEST, texte: "LAIT");
      expect(articles, hasLength(1));
      expect(articles.first.libelle, "Lait en poudre 400 g");
      expect(articles.first.prixDeVente, const Montant(3500));
      expect(articles.first.unite, UniteDeBase.piece);
    });

    test("ajoute le libelle de la declinaison quand elle n'est pas par defaut", () async {
      await ajouterDeclinaison("declinaison-2", libelle: "1 kg", prix: 8000);
      final articles = await depot.rechercher(boutiqueId: BOUTIQUE_TEST, texte: "lait");
      final libelles = articles.map((article) => article.libelle).toList();
      expect(libelles, contains("Lait en poudre 400 g 1 kg"));
    });

    test("exclut les declinaisons archivees", () async {
      await ajouterDeclinaison("declinaison-3", libelle: "Ancien", prix: 1, estArchive: true);
      final articles = await depot.rechercher(boutiqueId: BOUTIQUE_TEST, texte: "lait");
      expect(articles.map((article) => article.declinaisonId), isNot(contains("declinaison-3")));
    });

    test("ne sort jamais les produits d'une autre boutique", () async {
      final articles = await depot.rechercher(boutiqueId: "autre-boutique", texte: "lait");
      expect(articles, isEmpty);
    });

    test("un pourcentage saisi n'agit pas comme un joker", () async {
      final articles = await depot.rechercher(boutiqueId: BOUTIQUE_TEST, texte: "%");
      expect(articles, isEmpty);
    });

    test("retrouve une declinaison par son code-barres exact", () async {
      await ajouterDeclinaison(
        "declinaison-4",
        libelle: "Pack",
        prix: 9000,
        codeBarres: "6001234567890",
      );
      final trouve = await depot.parCodeBarres(
        boutiqueId: BOUTIQUE_TEST,
        codeBarres: "6001234567890",
      );
      expect(trouve?.declinaisonId, "declinaison-4");
      final absent = await depot.parCodeBarres(boutiqueId: BOUTIQUE_TEST, codeBarres: "000");
      expect(absent, isNull);
    });
  });
}
