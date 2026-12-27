import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/cas_d_usage/modifier_produit.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/demande_de_modification.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/catalogue/donnees/depot_de_produits_local.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/montant.dart";

import "../../aide_base_en_memoire.dart";
import "../../aides/depots_en_memoire.dart";

void main() {
  late BaseLocale base;
  late DepotDeProduitsLocal depot;
  late ModifierProduit modifier;
  final instant = DateTime.utc(2026, 12, 27);

  setUp(() async {
    base = creerBaseEnMemoire();
    await preparerCatalogue(base);
    depot = DepotDeProduitsLocal(base, HorlogeFixe(instant), GenerateurSequentiel());
    modifier = ModifierProduit(depotDeProduits: depot, horloge: HorlogeFixe(instant));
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

  DemandeDeModification demande(int minimum) {
    return DemandeDeModification(
      declinaisonId: "declinaison-a",
      boutiqueId: BOUTIQUE_TEST,
      role: Role.magasinier,
      nom: "Savon",
      prixDeVente: const Montant(1000),
      prixMinimum: Montant(minimum),
    );
  }

  test("le prix minimum est enregistre", () async {
    await modifier.executer(demande(800));
    final fiche = await depot.trouverFiche("declinaison-a");
    expect(fiche!.prixMinimum!.francs, 800);
  });

  test("un minimum au dessus du prix souhaite est refuse", () async {
    final resultat = await modifier.executer(demande(1200));
    expect(resultat.erreurOuNull, isNotNull);
  });
}
