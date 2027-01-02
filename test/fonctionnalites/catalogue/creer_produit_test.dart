import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/cas_d_usage/creer_produit.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/depots/depot_de_produits.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/demande_de_produit.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/erreurs_de_catalogue.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/fiche_de_produit.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/ligne_de_stock_produit.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/erreurs_de_vente.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/montant.dart";

import "../../aides/depots_en_memoire.dart";

class DepotDeProduitsEnMemoire implements DepotDeProduits {
  final List<String> declinaisonsCreees = [];
  final Set<String> codesExistants = {};
  String? derniereCategorie;
  String? dernierCodeBarres;
  int? dernierSeuil;
  String? dernierNom;

  @override
  Future<bool> codeBarresExiste({required String boutiqueId, required String codeBarres}) async {
    return codesExistants.contains(codeBarres);
  }

  @override
  Future<void> creerProduitSimple({
    required String produitId,
    required String declinaisonId,
    required String boutiqueId,
    required String nom,
    required UniteDeBase unite,
    required Montant prixDeVente,
    required DateTime creeLe,
    String? categorie,
    String? codeBarres,
    int? seuilDAlerte,
    String? auteurId,
    String? cheminPhoto,
  }) async {
    declinaisonsCreees.add(declinaisonId);
    dernierNom = nom;
    derniereCategorie = categorie;
    dernierCodeBarres = codeBarres;
    dernierSeuil = seuilDAlerte;
  }

  @override
  Future<List<LigneDeStockProduit>> listerAvecStock({
    required String boutiqueId,
    String texte = "",
  }) async {
    return const [];
  }

  @override
  Future<bool> codeBarresPrisParUnAutre({
    required String boutiqueId,
    required String codeBarres,
    required String declinaisonId,
  }) async {
    return codesExistants.contains(codeBarres);
  }

  @override
  Future<FicheDeProduit?> trouverFiche(String declinaisonId) async => null;

  @override
  Future<void> modifierProduitSimple({
    required String declinaisonId,
    required String nom,
    required Montant prixDeVente,
    required DateTime modifieLe,
    String? categorie,
    Montant? prixMinimum,
    String? codeBarres,
    int? seuilDAlerte,
    String? auteurId,
    String? cheminPhoto,
  }) async {}

  @override
  Future<void> archiverProduit({
    required String declinaisonId,
    required DateTime modifieLe,
  }) async {}

  @override
  Future<List<FicheDeProduit>> listerArchives(String boutiqueId) async => const [];

  @override
  Future<void> restaurerProduit({
    required String declinaisonId,
    required DateTime modifieLe,
  }) async {}
}

DemandeDeProduit demande({
  Role role = Role.magasinier,
  String nom = "Lait en poudre",
  int prix = 3500,
  String? codeBarres,
  String? categorie,
  int? seuil,
}) {
  return DemandeDeProduit(
    boutiqueId: "boutique-1",
    role: role,
    nom: nom,
    unite: UniteDeBase.piece,
    prixDeVente: Montant(prix),
    codeBarres: codeBarres,
    categorie: categorie,
    seuilDAlerte: seuil,
  );
}

void main() {
  late DepotDeProduitsEnMemoire depot;
  late CreerProduit cas;

  setUp(() {
    depot = DepotDeProduitsEnMemoire();
    cas = CreerProduit(
      depotDeProduits: depot,
      horloge: HorlogeFixe(DateTime.utc(2026, 10, 19, 9)),
      generateur: GenerateurSequentiel(),
    );
  });

  group("CreerProduit", () {
    test("cree le produit et rend l'identifiant de sa declinaison", () async {
      final resultat = await cas.executer(demande(nom: "  Lait en poudre  ", categorie: " "));
      expect(resultat.valeurOuNull, isNotNull);
      expect(depot.declinaisonsCreees, [resultat.valeurOuNull]);
      expect(depot.dernierNom, "Lait en poudre");
      expect(depot.derniereCategorie, isNull);
    });

    test("le vendeur n'a pas le droit de creer un produit", () async {
      final resultat = await cas.executer(demande(role: Role.vendeur));
      expect(resultat.erreurOuNull, isA<PermissionRefusee>());
      expect(depot.declinaisonsCreees, isEmpty);
    });

    test("refuse un nom vide, un prix nul et un seuil negatif", () async {
      expect((await cas.executer(demande(nom: " "))).erreurOuNull, isA<ProduitInvalide>());
      expect((await cas.executer(demande(prix: 0))).erreurOuNull, isA<ProduitInvalide>());
      expect((await cas.executer(demande(seuil: -1))).erreurOuNull, isA<ProduitInvalide>());
      expect(depot.declinaisonsCreees, isEmpty);
    });

    test("refuse un code-barres deja utilise dans la boutique", () async {
      depot.codesExistants.add("6001");
      final resultat = await cas.executer(demande(codeBarres: " 6001 "));
      expect(resultat.erreurOuNull, isA<CodeBarresDejaUtilise>());
    });

    test("un code-barres vide est ignore", () async {
      await cas.executer(demande(codeBarres: "  "));
      expect(depot.dernierCodeBarres, isNull);
    });
  });
}
