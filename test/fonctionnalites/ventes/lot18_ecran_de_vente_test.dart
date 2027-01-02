import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/article_de_caisse.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/article_de_grille.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/credit/domaine/entites/client_credit.dart";
import "package:go_mystock/fonctionnalites/credit/presentation/feuille_encaissement_credit.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/ligne_de_panier.dart";
import "package:go_mystock/noyau/theme/theme_go_mystock.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

void main() {
  ArticleDeGrille item(
    String id,
    String nom, {
    String? categorie,
    DateTime? derniereVente,
    int stock = 10,
    String? codeBarres,
  }) {
    return ArticleDeGrille(
      article: ArticleDeCaisse(
        declinaisonId: id,
        libelle: nom,
        prixDeVente: const Montant(500),
        unite: UniteDeBase.piece,
        codeBarres: codeBarres,
      ),
      categorie: categorie,
      stockDisponible: stock,
      derniereVente: derniereVente,
    );
  }

  group("GrilleDeCaisse", () {
    test("recents limite a 12 et trie du plus recent au plus ancien", () {
      final base = DateTime.utc(2027, 1, 1);
      final articles = [
        for (var i = 0; i < 15; i++)
          item("d$i", "Produit $i", derniereVente: base.add(Duration(minutes: i))),
      ];
      final recents = GrilleDeCaisse.filtrer(articles: articles, filtre: FILTRE_RECENTS);
      expect(recents.length, 12);
      expect(recents.first.article.declinaisonId, "d14");
      expect(recents.last.article.declinaisonId, "d3");
    });

    test("sans vente, recents affiche les premiers par ordre alphabetique", () {
      final articles = [
        item("d1", "Sucre"),
        item("d2", "Beurre"),
        item("d3", "Huile"),
      ];
      final recents = GrilleDeCaisse.filtrer(articles: articles, filtre: FILTRE_RECENTS);
      expect(recents.map((e) => e.article.libelle).toList(), ["Beurre", "Huile", "Sucre"]);
    });

    test("filtre par categorie et recherche par nom ou code-barres", () {
      final articles = [
        item("d1", "Lait", categorie: "Boissons", codeBarres: "111"),
        item("d2", "Eau", categorie: "boissons", codeBarres: "222"),
        item("d3", "Riz", categorie: "Alimentation", codeBarres: "333"),
      ];
      expect(GrilleDeCaisse.extraireCategories(articles), ["Alimentation", "Boissons"]);
      final boissons = GrilleDeCaisse.filtrer(articles: articles, filtre: "Boissons");
      expect(boissons.map((e) => e.article.libelle).toList(), ["Eau", "Lait"]);
      final parCode = GrilleDeCaisse.filtrer(articles: articles, filtre: "Boissons", recherche: "333");
      expect(parCode.map((e) => e.article.libelle).toList(), ["Riz"]);
    });
  });

  group("FeuilleEncaissementCredit (Normal et Lebalma)", () {
    final lignes = [
      const LigneDePanier(
        declinaisonId: "a",
        libelle: "Lait",
        quantite: Quantite(1),
        prixUnitaire: Montant(600),
      ),
      const LigneDePanier(
        declinaisonId: "b",
        libelle: "Sucre",
        quantite: Quantite(1),
        prixUnitaire: Montant(400),
      ),
    ];

    Widget envelopper(Widget enfant) {
      return ProviderScope(
        child: MaterialApp(
          theme: ThemeGoMyStock.clair,
          home: Scaffold(body: enfant),
        ),
      );
    }

    testWidgets("Normal refuse un montant inferieur au total", (tester) async {
      await tester.pumpWidget(
        envelopper(
          FeuilleEncaissementCredit(
            total: const Montant(1000),
            lignes: lignes,
            modeLebalma: false,
          ),
        ),
      );
      await tester.enterText(find.byType(TextField).first, "500");
      await tester.pump();
      await tester.tap(find.text("Confirmer l'encaissement"));
      await tester.pump();
      expect(
        find.textContaining("En mode Normal, le montant reçu doit couvrir le total"),
        findsOneWidget,
      );
    });

    testWidgets("Lebalma coche les articles et affiche le resume et les etats", (tester) async {
      final client = ResumeClient(
        client: ClientCredit(
          id: "c1",
          boutiqueId: "b1",
          nom: "Amadou",
          telephone: "+221 77 123 45 67",
          plafondCredit: const Montant(5000),
          creeLe: DateTime.utc(2027, 1, 1),
        ),
        dettes: const [],
        maintenant: DateTime.utc(2027, 1, 2),
      );

      await tester.pumpWidget(
        envelopper(
          FeuilleEncaissementCredit(
            total: const Montant(1000),
            lignes: lignes,
            modeLebalma: true,
            clients: [client],
            clientInitialId: "c1",
          ),
        ),
      );

      // verifie que le solde et le plafond du client sont visibles
      expect(
        find.textContaining("Plafond : ${const Montant(5000).formater()}"),
        findsOneWidget,
      );

      // coche Lait (600 F) : montant recu s'ajuste a 600
      await tester.tap(find.text("Lait"));
      await tester.pump();
      expect(find.text("600"), findsOneWidget);

      // saisie manuelle a 700 F : resume "Paye 700 F. Reste a payer 300 F."
      final champMontant = find.widgetWithText(TextField, "Montant reçu (FCFA)");
      await tester.ensureVisible(champMontant);
      await tester.enterText(champMontant, "700");
      await tester.pump();
      expect(
        find.text(
          "Payé ${const Montant(700).formater()}. Reste à payer ${const Montant(300).formater()}.",
        ),
        findsOneWidget,
      );
      expect(find.text("Payée"), findsOneWidget);
      expect(find.text("En partie"), findsOneWidget);
    });

    testWidgets("Lebalma detecte un doublon de telephone avec +221 et espaces", (tester) async {
      final client = ResumeClient(
        client: ClientCredit(
          id: "c1",
          boutiqueId: "b1",
          nom: "Fatou",
          telephone: "+221 77 123 45 67",
          plafondCredit: const Montant(10000),
          creeLe: DateTime.utc(2027, 1, 1),
        ),
        dettes: const [],
        maintenant: DateTime.utc(2027, 1, 2),
      );

      await tester.pumpWidget(
        envelopper(
          FeuilleEncaissementCredit(
            total: const Montant(1000),
            lignes: lignes,
            modeLebalma: true,
            clients: [client],
          ),
        ),
      );

      await tester.tap(find.text("Nouveau client"));
      await tester.pump();
      await tester.enterText(find.widgetWithText(TextField, "Nom du client (obligatoire)"), "Fatou 2");
      await tester.enterText(
        find.widgetWithText(TextField, "Téléphone (ex. +221 77 123 45 67)"),
        "771234567",
      );
      final boutonEnregistrer = find.text("Enregistrer le Lebalma");
      await tester.ensureVisible(boutonEnregistrer);
      await tester.tap(boutonEnregistrer);
      await tester.pump();

      expect(find.textContaining("appartient déjà à Fatou"), findsOneWidget);
    });

    testWidgets("Lebalma entierement paye signale qu'aucune dette ne sera creee", (tester) async {
      await tester.pumpWidget(
        envelopper(
          FeuilleEncaissementCredit(
            total: const Montant(1000),
            lignes: lignes,
            modeLebalma: true,
          ),
        ),
      );

      await tester.enterText(find.widgetWithText(TextField, "Montant reçu (FCFA)"), "1000");
      await tester.pump();
      expect(find.text("Tout est payé : aucune dette ne sera créée."), findsOneWidget);
    });
  });
}
