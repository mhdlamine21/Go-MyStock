import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/cas_d_usage/archiver_produit.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/cas_d_usage/modifier_produit.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/cas_d_usage/restaurer_produit.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/demande_de_modification.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/erreurs_de_catalogue.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/catalogue/donnees/depot_de_produits_local.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/mouvement_de_stock.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/fonctionnalites/stock/donnees/depot_de_stock_local.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/erreurs_de_vente.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";
import "package:go_mystock/noyau/types/resultat.dart";

import "../../aide_base_en_memoire.dart";
import "../../aides/depots_en_memoire.dart";

void main() {
  late BaseLocale base;
  late DepotDeProduitsLocal depot;
  late DepotDeStockLocal depotDeStock;
  late ModifierProduit modifier;
  late ArchiverProduit archiver;
  late RestaurerProduit restaurer;
  final horloge = HorlogeFixe(DateTime.utc(2026, 10, 22, 9));

  Future<void> creer(String id, {String? codeBarres}) {
    return depot.creerProduitSimple(
      produitId: "produit-$id",
      declinaisonId: "declinaison-$id",
      boutiqueId: BOUTIQUE_TEST,
      nom: "Savon $id",
      unite: UniteDeBase.piece,
      prixDeVente: const Montant(500),
      creeLe: DateTime.utc(2026, 10, 1),
      codeBarres: codeBarres,
      seuilDAlerte: 5,
    );
  }

  DemandeDeModification demande(
    String id, {
    Role role = Role.magasinier,
    String nom = "Savon neuf",
    int prix = 650,
    String? codeBarres,
    int? seuil,
    String boutiqueId = BOUTIQUE_TEST,
  }) {
    return DemandeDeModification(
      declinaisonId: "declinaison-$id",
      boutiqueId: boutiqueId,
      role: role,
      nom: nom,
      prixDeVente: Montant(prix),
      codeBarres: codeBarres,
      seuilDAlerte: seuil,
    );
  }

  // un stock negatif ne peut venir que d'un ajustement : une reception est toujours positive
  Future<void> changerLeStock(String id, int variation) async {
    var type = TypeDeMouvement.reception;
    if (variation < 0) {
      type = TypeDeMouvement.ajustementInventaire;
    }
    final mouvement = MouvementDeStock.creer(
      id: "m-$id",
      boutiqueId: BOUTIQUE_TEST,
      emplacementId: EMPLACEMENT_TEST,
      declinaisonId: "declinaison-$id",
      type: type,
      variation: Quantite(variation),
      horodatage: DateTime.utc(2026, 10, 22, 8),
      utilisateurId: "utilisateur-1",
      operationId: "operation-$id",
      motif: "test",
    ).valeurOuNull!;
    await depotDeStock.enregistrerOperation(
      operationId: "operation-$id",
      mouvements: [mouvement],
    );
  }

  setUp(() async {
    base = creerBaseEnMemoire();
    await preparerCatalogue(base);
    depot = DepotDeProduitsLocal(base, horloge, GenerateurSequentiel());
    depotDeStock = DepotDeStockLocal(base, horloge);
    modifier = ModifierProduit(depotDeProduits: depot, horloge: horloge);
    archiver = ArchiverProduit(
      depotDeProduits: depot,
      depotDeStock: depotDeStock,
      horloge: horloge,
    );
    restaurer = RestaurerProduit(depotDeProduits: depot, horloge: horloge);
    await creer("a", codeBarres: "6001");
    await creer("b", codeBarres: "6002");
  });

  tearDown(() async {
    await base.close();
  });

  group("ModifierProduit", () {
    test("change le nom, le prix, le code-barres et le seuil", () async {
      final resultat = await modifier.executer(demande("a", codeBarres: "7777", seuil: 12));
      expect(resultat.estSucces, isTrue);
      final fiche = (await depot.trouverFiche("declinaison-a"))!;
      expect(fiche.nom, "Savon neuf");
      expect(fiche.prixDeVente, const Montant(650));
      expect(fiche.codeBarres, "7777");
      expect(fiche.seuilDAlerte, 12);
    });

    test("un champ vide retire le code-barres et le seuil", () async {
      await modifier.executer(demande("a"));
      final fiche = (await depot.trouverFiche("declinaison-a"))!;
      expect(fiche.codeBarres, isNull);
      expect(fiche.seuilDAlerte, isNull);
    });

    test("garde son propre code-barres sans le declarer en double", () async {
      final resultat = await modifier.executer(demande("a", codeBarres: "6001"));
      expect(resultat.estSucces, isTrue);
    });

    test("refuse le code-barres d'un autre produit", () async {
      final resultat = await modifier.executer(demande("a", codeBarres: "6002"));
      expect(resultat.erreurOuNull, isA<CodeBarresDejaUtilise>());
      expect((await depot.trouverFiche("declinaison-a"))!.nom, "Savon a");
    });

    test("refuse un nom vide et un prix nul", () async {
      final sansNom = await modifier.executer(demande("a", nom: " "));
      final sansPrix = await modifier.executer(demande("a", prix: 0));
      expect(sansNom.erreurOuNull, isA<ProduitInvalide>());
      expect(sansPrix.erreurOuNull, isA<ProduitInvalide>());
    });

    test("un vendeur ne peut pas modifier", () async {
      final resultat = await modifier.executer(demande("a", role: Role.vendeur));
      expect(resultat.erreurOuNull, isA<PermissionRefusee>());
    });

    test("un produit inconnu ou d'une autre boutique est refuse", () async {
      expect((await modifier.executer(demande("zz"))).erreurOuNull, isA<ProduitInconnu>());
      final autre = await modifier.executer(demande("a", boutiqueId: "autre-boutique"));
      expect(autre.erreurOuNull, isA<ProduitInconnu>());
    });

    test("la modification se voit dans la liste du stock", () async {
      await modifier.executer(demande("a"));
      final lignes = await depot.listerAvecStock(boutiqueId: BOUTIQUE_TEST, texte: "neuf");
      expect(lignes, hasLength(1));
      expect(lignes.first.prixDeVente, const Montant(650));
    });
  });

  group("ArchiverProduit", () {
    Future<Resultat<void>> archiverLe(String id, {Role role = Role.magasinier}) {
      return archiver.executer(
        declinaisonId: "declinaison-$id",
        boutiqueId: BOUTIQUE_TEST,
        role: role,
      );
    }

    test("archive un produit sans stock : il quitte la liste mais reste lisible", () async {
      final resultat = await archiverLe("a");
      expect(resultat.estSucces, isTrue);
      final lignes = await depot.listerAvecStock(boutiqueId: BOUTIQUE_TEST);
      final identifiants = lignes.map((ligne) => ligne.declinaisonId).toList();
      expect(identifiants, contains("declinaison-b"));
      expect(identifiants, isNot(contains("declinaison-a")));
      expect((await depot.trouverFiche("declinaison-a"))!.estArchive, isTrue);
    });

    test("refuse d'archiver un produit qui a du stock", () async {
      await changerLeStock("a", 4);
      final resultat = await archiverLe("a");
      expect(resultat.erreurOuNull, isA<ProduitEncoreEnStock>());
      expect((await depot.trouverFiche("declinaison-a"))!.estArchive, isFalse);
    });

    test("refuse aussi un stock negatif, anomalie encore a regler", () async {
      await changerLeStock("a", -2);
      final resultat = await archiverLe("a");
      expect(resultat.erreurOuNull, isA<ProduitEncoreEnStock>());
    });

    test("archiver deux fois est sans effet", () async {
      await archiverLe("a");
      final resultat = await archiverLe("a");
      expect(resultat.estSucces, isTrue);
    });

    test("un vendeur ne peut pas archiver", () async {
      final resultat = await archiverLe("a", role: Role.vendeur);
      expect(resultat.erreurOuNull, isA<PermissionRefusee>());
    });

    test("un code-barres archive reste reserve", () async {
      await archiverLe("a");
      final pris = await depot.codeBarresPrisParUnAutre(
        boutiqueId: BOUTIQUE_TEST,
        codeBarres: "6001",
        declinaisonId: "declinaison-b",
      );
      expect(pris, isTrue);
    });
  });

  group("RestaurerProduit", () {
    Future<Resultat<void>> restaurerLe(
      String id, {
      Role role = Role.magasinier,
      String boutiqueId = BOUTIQUE_TEST,
    }) {
      return restaurer.executer(
        declinaisonId: "declinaison-$id",
        boutiqueId: boutiqueId,
        role: role,
      );
    }

    Future<void> archiverLe(String id) async {
      await archiver.executer(
        declinaisonId: "declinaison-$id",
        boutiqueId: BOUTIQUE_TEST,
        role: Role.magasinier,
      );
    }

    test("la liste des archives ne contient que les produits archives", () async {
      expect(await depot.listerArchives(BOUTIQUE_TEST), isEmpty);
      await archiverLe("a");
      final archives = await depot.listerArchives(BOUTIQUE_TEST);
      expect(archives.map((fiche) => fiche.declinaisonId), ["declinaison-a"]);
      expect(archives.single.estArchive, isTrue);
      expect(await depot.listerArchives("autre-boutique"), isEmpty);
    });

    test("restaurer remet le produit dans la liste et le retire des archives", () async {
      await archiverLe("a");
      final resultat = await restaurerLe("a");
      expect(resultat.estSucces, isTrue);
      final lignes = await depot.listerAvecStock(boutiqueId: BOUTIQUE_TEST);
      expect(lignes.map((ligne) => ligne.declinaisonId), contains("declinaison-a"));
      expect(await depot.listerArchives(BOUTIQUE_TEST), isEmpty);
    });

    test("restaurer un produit deja en rayon est sans effet", () async {
      final resultat = await restaurerLe("a");
      expect(resultat.estSucces, isTrue);
    });

    test("un vendeur ne peut pas restaurer", () async {
      await archiverLe("a");
      final resultat = await restaurerLe("a", role: Role.vendeur);
      expect(resultat.erreurOuNull, isA<PermissionRefusee>());
      expect((await depot.trouverFiche("declinaison-a"))!.estArchive, isTrue);
    });

    test("un produit d'une autre boutique est inconnu", () async {
      await archiverLe("a");
      final resultat = await restaurerLe("a", boutiqueId: "autre-boutique");
      expect(resultat.erreurOuNull, isA<ProduitInconnu>());
    });

    test("le code-barres d'un produit archive reste reserve jusqu'a sa restauration", () async {
      await archiverLe("a");
      expect(
        await depot.codeBarresExiste(boutiqueId: BOUTIQUE_TEST, codeBarres: "6001"),
        isTrue,
      );
    });
  });
}
