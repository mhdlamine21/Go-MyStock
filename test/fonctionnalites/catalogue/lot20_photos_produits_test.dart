import "package:drift/native.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/catalogue/donnees/depot_de_produits_local.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/vignette_produit.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/theme/theme_go_mystock.dart";
import "package:go_mystock/noyau/types/montant.dart";

import "../../aides/depots_en_memoire.dart";

void main() {
  test("cheminPhoto est enregistre, relu puis retire sans bloquer le produit", () async {
    final base = BaseLocale(NativeDatabase.memory());
    addTearDown(base.close);
    final horloge = HorlogeFixe(DateTime.utc(2027, 1, 2, 10, 0));
    final depot = DepotDeProduitsLocal(base, horloge, GenerateurSequentiel());

    await base.into(base.boutiques).insert(
          BoutiquesCompanion.insert(
            id: "b1",
            nom: "Boutique Teranga",
            creeLe: horloge.maintenant(),
          ),
        );

    await depot.creerProduitSimple(
      produitId: "p1",
      declinaisonId: "d1",
      boutiqueId: "b1",
      nom: "Huile",
      unite: UniteDeBase.millilitre,
      prixDeVente: const Montant(1500),
      creeLe: horloge.maintenant(),
      cheminPhoto: "/data/photos/huile.jpg",
    );

    final fiche = await depot.trouverFiche("d1");
    expect(fiche, isNotNull);
    expect(fiche!.cheminPhoto, "/data/photos/huile.jpg");

    final liste = await depot.listerAvecStock(boutiqueId: "b1");
    expect(liste.single.cheminPhoto, "/data/photos/huile.jpg");

    await depot.modifierProduitSimple(
      declinaisonId: "d1",
      nom: "Huile",
      prixDeVente: const Montant(1500),
      modifieLe: horloge.maintenant(),
      cheminPhoto: null,
    );

    final ficheSansPhoto = await depot.trouverFiche("d1");
    expect(ficheSansPhoto!.cheminPhoto, isNull);
  });

  testWidgets("VignetteProduit affiche une icone propre sans photo", (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeGoMyStock.clair,
        home: const Scaffold(
          body: VignetteProduit(cheminPhoto: null, taille: 48),
        ),
      ),
    );
    expect(find.byIcon(Icons.inventory_2_outlined), findsOneWidget);
  });
}
