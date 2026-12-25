import "dart:convert";

import "package:drift/drift.dart" hide isNotNull, isNull;
import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/catalogue/donnees/depot_de_produits_local.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/operation_en_attente.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/montant.dart";

import "../../aide_base_en_memoire.dart";
import "../../aides/depots_en_memoire.dart";

DateTime instantPlusTard() => DateTime.utc(2026, 10, 24, 10);

void main() {
  late BaseLocale base;
  late DepotDeProduitsLocal depot;
  final instant = DateTime.utc(2026, 10, 19);

  Future<void> creer(String id, String nom, {String? codeBarres, int? seuil}) {
    return depot.creerProduitSimple(
      produitId: "produit-$id",
      declinaisonId: "declinaison-$id",
      boutiqueId: BOUTIQUE_TEST,
      nom: nom,
      unite: UniteDeBase.piece,
      prixDeVente: const Montant(1000),
      creeLe: instant,
      codeBarres: codeBarres,
      seuilDAlerte: seuil,
    );
  }

  Future<void> mouvement(String declinaisonId, int variation, String id) async {
    await base.into(base.mouvementsDeStock).insert(
          MouvementsDeStockCompanion.insert(
            id: id,
            boutiqueId: BOUTIQUE_TEST,
            emplacementId: EMPLACEMENT_TEST,
            declinaisonId: declinaisonId,
            typeDeMouvement: TypeDeMouvement.reception,
            variation: variation,
            horodatage: instant,
            utilisateurId: "utilisateur-1",
            operationId: "operation-$id",
          ),
        );
  }

  setUp(() async {
    base = creerBaseEnMemoire();
    await preparerCatalogue(base);
    depot = DepotDeProduitsLocal(
      base,
      HorlogeFixe(DateTime.utc(2026, 10, 24, 9)),
      GenerateurSequentiel(),
    );
  });

  tearDown(() async {
    await base.close();
  });

  group("DepotDeProduitsLocal", () {
    test("la liste donne le stock courant, somme des mouvements", () async {
      await creer("a", "Savon", seuil: 5);
      await mouvement("declinaison-a", 10, "m1");
      await mouvement("declinaison-a", -3, "m2");
      final lignes = await depot.listerAvecStock(boutiqueId: BOUTIQUE_TEST);
      final savon = lignes.firstWhere((ligne) => ligne.declinaisonId == "declinaison-a");
      expect(savon.stock.unites, 7);
      expect(savon.libelle, "Savon");
      expect(savon.seuilDAlerte, 5);
    });

    test("un produit sans mouvement a un stock de zero, en rupture", () async {
      await creer("b", "Sucre");
      final lignes = await depot.listerAvecStock(boutiqueId: BOUTIQUE_TEST);
      final sucre = lignes.firstWhere((ligne) => ligne.declinaisonId == "declinaison-b");
      expect(sucre.stock.unites, 0);
      expect(sucre.estEnRupture, isTrue);
    });

    test("la liste est triee par nom et filtree par texte", () async {
      await creer("c", "Zeste");
      await creer("d", "Allumettes");
      final toutes = await depot.listerAvecStock(boutiqueId: BOUTIQUE_TEST);
      final noms = toutes.map((ligne) => ligne.libelle).toList();
      expect(noms, [...noms]..sort());
      final filtrees = await depot.listerAvecStock(boutiqueId: BOUTIQUE_TEST, texte: "allu");
      expect(filtrees.map((ligne) => ligne.libelle), ["Allumettes"]);
    });

    test("un pourcentage tape n'agit pas comme un joker", () async {
      await creer("e", "Huile");
      final lignes = await depot.listerAvecStock(boutiqueId: BOUTIQUE_TEST, texte: "%");
      expect(lignes.length, (await depot.listerAvecStock(boutiqueId: BOUTIQUE_TEST)).length);
    });

    test("le code-barres existant est detecte dans la bonne boutique seulement", () async {
      await creer("f", "Cafe", codeBarres: "6009");
      expect(await depot.codeBarresExiste(boutiqueId: BOUTIQUE_TEST, codeBarres: "6009"), isTrue);
      expect(await depot.codeBarresExiste(boutiqueId: "autre", codeBarres: "6009"), isFalse);
      expect(await depot.codeBarresExiste(boutiqueId: BOUTIQUE_TEST, codeBarres: "0000"), isFalse);
    });

    test("un stock negatif est signale comme anomalie", () async {
      await creer("g", "Beurre");
      await mouvement("declinaison-g", -2, "m3");
      final lignes = await depot.listerAvecStock(boutiqueId: BOUTIQUE_TEST, texte: "beurre");
      expect(lignes.single.estEnAnomalie, isTrue);
    });
  });

  group("envoi du catalogue au serveur", () {
    Future<List<Map<String, Object?>>> charges() async {
      final lignes = await (base.select(base.operationsEnAttente)
            ..where((table) => table.typeDOperation.equalsValue(TypeDOperation.produit))
            ..orderBy([(table) => OrderingTerm.asc(table.id)]))
          .get();
      return lignes
          .map((ligne) => jsonDecode(ligne.chargeJson) as Map<String, Object?>)
          .toList();
    }

    test("creer un produit met une operation produit en attente", () async {
      await creer("a", "Savon", codeBarres: "611", seuil: 5);
      final envoyees = await charges();
      expect(envoyees, hasLength(1));
      final produit = envoyees.single["produit"]! as Map<String, Object?>;
      final declinaisons = envoyees.single["declinaisons"]! as List<Object?>;
      expect(produit["id"], "produit-a");
      expect(produit["boutiqueId"], BOUTIQUE_TEST);
      expect(produit["unite"], "piece");
      expect(produit["estArchive"], false);
      final declinaison = declinaisons.single! as Map<String, Object?>;
      expect(declinaison["codeBarres"], "611");
      expect(declinaison["seuilDAlerte"], 5);
      expect(declinaison["prixDeVente"], 1000);
    });

    test("modifier, archiver et restaurer envoient chacun l'etat complet", () async {
      await creer("a", "Savon");
      final plus = instantPlusTard();
      await depot.modifierProduitSimple(
        declinaisonId: "declinaison-a",
        nom: "Savon de Marseille",
        prixDeVente: const Montant(1200),
        modifieLe: plus,
      );
      await depot.archiverProduit(declinaisonId: "declinaison-a", modifieLe: plus);
      await depot.restaurerProduit(declinaisonId: "declinaison-a", modifieLe: plus);
      final envoyees = await charges();
      expect(envoyees, hasLength(4));
      final nomsEtEtats = envoyees.map((charge) {
        final produit = charge["produit"]! as Map<String, Object?>;
        return "${produit["nom"]}:${produit["estArchive"]}";
      }).toList();
      expect(nomsEtEtats, [
        "Savon:false",
        "Savon de Marseille:false",
        "Savon de Marseille:true",
        "Savon de Marseille:false",
      ]);
    });
  });
}
