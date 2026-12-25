import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/cas_d_usage/creer_produit.dart";
import "package:go_mystock/fonctionnalites/importation/domaine/cas_d_usage/importer_produits.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";

import "../../aides/depots_en_memoire.dart";
import "../catalogue/creer_produit_test.dart" show DepotDeProduitsEnMemoire;

void main() {
  late DepotDeProduitsEnMemoire depot;
  late ImporterProduits cas;

  setUp(() {
    depot = DepotDeProduitsEnMemoire();
    cas = ImporterProduits(
      creerProduit: CreerProduit(
        depotDeProduits: depot,
        horloge: HorlogeFixe(DateTime.utc(2026, 10, 24, 9)),
        generateur: GenerateurSequentiel(),
      ),
    );
  });

  group("ImporterProduits", () {
    test("l'apercu n'ecrit rien dans le catalogue", () {
      final resultat = cas.apercu(texte: "nom;prix\nLait;3500\n", role: Role.gerant);
      expect(resultat.valeurOuNull!.produits.length, 1);
      expect(depot.declinaisonsCreees, isEmpty);
    });

    test("le vendeur ne peut ni voir l'apercu ni importer", () async {
      final apercu = cas.apercu(texte: "nom;prix\nLait;3500\n", role: Role.vendeur);
      expect(apercu.erreurOuNull!.code, "permission_refusee");
      final bilan = await cas.importer(boutiqueId: "boutique-1", role: Role.vendeur, produits: []);
      expect(bilan.erreurOuNull!.code, "permission_refusee");
    });

    test("cree chaque produit valide", () async {
      final apercu = cas.apercu(texte: "nom;prix\nLait;3500\nSucre;700\n", role: Role.gerant);
      final bilan = await cas.importer(
        boutiqueId: "boutique-1",
        role: Role.gerant,
        produits: apercu.valeurOuNull!.produits,
      );
      expect(bilan.valeurOuNull!.nombreCrees, 2);
      expect(bilan.valeurOuNull!.erreurs, isEmpty);
      expect(depot.declinaisonsCreees.length, 2);
    });

    test("un code-barres deja pris refuse seulement sa ligne", () async {
      depot.codesExistants.add("123");
      final apercu = cas.apercu(
        texte: "nom;prix;code\nLait;3500;123\nSucre;700;456\n",
        role: Role.gerant,
      );
      final bilan = await cas.importer(
        boutiqueId: "boutique-1",
        role: Role.gerant,
        produits: apercu.valeurOuNull!.produits,
      );
      expect(bilan.valeurOuNull!.nombreCrees, 1);
      final erreur = bilan.valeurOuNull!.erreurs.single;
      expect(erreur.numeroDeLigne, 2);
      expect(erreur.code, "code_barres_deja_utilise");
      expect(depot.dernierCodeBarres, "456");
    });
  });
}
