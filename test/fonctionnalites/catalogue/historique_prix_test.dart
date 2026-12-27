import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/catalogue/donnees/depot_de_produits_local.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/montant.dart";

import "../../aide_base_en_memoire.dart";
import "../../aides/depots_en_memoire.dart";

void main() {
  late BaseLocale base;
  late DepotDeProduitsLocal depot;
  final instant = DateTime.utc(2026, 12, 26);

  setUp(() async {
    base = creerBaseEnMemoire();
    await preparerCatalogue(base);
    depot = DepotDeProduitsLocal(base, HorlogeFixe(instant), GenerateurSequentiel());
    await depot.creerProduitSimple(
      produitId: "produit-a",
      declinaisonId: "declinaison-a",
      boutiqueId: BOUTIQUE_TEST,
      nom: "Savon",
      unite: UniteDeBase.piece,
      prixDeVente: const Montant(1000),
      creeLe: instant,
    );
  });

  tearDown(() async {
    await base.close();
  });

  Future<void> modifier(int prix) {
    return depot.modifierProduitSimple(
      declinaisonId: "declinaison-a",
      nom: "Savon",
      prixDeVente: Montant(prix),
      modifieLe: instant,
    );
  }

  test("changer le prix garde l'ancien et le nouveau", () async {
    await modifier(1200);
    final lignes = await base.select(base.historiquePrix).get();
    expect(lignes.length, 1);
    expect(lignes.single.ancienPrix, 1000);
    expect(lignes.single.nouveauPrix, 1200);
  });

  test("garder le meme prix n'ajoute rien", () async {
    await modifier(1000);
    expect(await base.select(base.historiquePrix).get(), isEmpty);
  });
}
