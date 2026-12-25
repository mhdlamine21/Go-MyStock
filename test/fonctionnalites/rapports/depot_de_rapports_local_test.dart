import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/rapports/donnees/depot_de_rapports_local.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/mouvement_de_stock.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/fonctionnalites/stock/donnees/depot_de_stock_local.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

import "../../aide_base_en_memoire.dart";

void main() {
  late BaseLocale base;
  late DepotDeRapportsLocal depot;
  late DepotDeStockLocal stock;

  MouvementDeStock mouvement(
    String id,
    TypeDeMouvement type,
    int variation, {
    required String operation,
    String? motif,
    DateTime? horodatage,
  }) {
    return MouvementDeStock.creer(
      id: id,
      boutiqueId: BOUTIQUE_TEST,
      emplacementId: EMPLACEMENT_TEST,
      declinaisonId: DECLINAISON_TEST,
      lotId: "A",
      type: type,
      variation: Quantite(variation),
      horodatage: horodatage ?? DateTime.utc(2026, 10, 20, 9),
      utilisateurId: "u1",
      operationId: operation,
      motif: motif,
    ).valeurOuNull!;
  }

  setUp(() async {
    base = creerBaseEnMemoire();
    await preparerCatalogue(base);
    await ajouterLot(base, id: "A");
    await base.into(base.coutsLots).insert(
          CoutsLotsCompanion.insert(lotId: "A", coutUnitaire: 2500),
        );
    depot = DepotDeRapportsLocal(base);
    stock = DepotDeStockLocal(base, HorlogeFixe(DateTime.utc(2026, 10, 20, 9)));
    await stock.enregistrerOperation(
      operationId: "reception-1",
      mouvements: [mouvement("r1", TypeDeMouvement.reception, 20, operation: "reception-1")],
    );
  });

  tearDown(() async {
    await base.close();
  });

  test("lit les pertes, casses et dons avec le cout du lot", () async {
    await stock.enregistrerOperation(
      operationId: "perte-1",
      mouvements: [
        mouvement("p1", TypeDeMouvement.perte, -2, operation: "perte-1", motif: "Vol"),
      ],
    );
    final sorties = await depot.sortiesPerdues(
      boutiqueId: BOUTIQUE_TEST,
      debut: DateTime.utc(2026, 10, 15),
      fin: DateTime.utc(2026, 10, 22),
    );
    expect(sorties, hasLength(1));
    expect(sorties.first.quantite, const Quantite(2));
    expect(sorties.first.motif, "Vol");
    expect(sorties.first.coutUnitaire, const Montant(2500));
    expect(sorties.first.diviseurDePrix, 1);
  });

  test("ignore les receptions, les ventes et les sorties hors periode", () async {
    await stock.enregistrerOperation(
      operationId: "vente-1",
      mouvements: [mouvement("v1", TypeDeMouvement.vente, -1, operation: "vente-1")],
    );
    await stock.enregistrerOperation(
      operationId: "perte-vieille",
      mouvements: [
        mouvement(
          "p0",
          TypeDeMouvement.perte,
          -1,
          operation: "perte-vieille",
          motif: "Vol",
          horodatage: DateTime.utc(2026, 9, 1),
        ),
      ],
    );
    final sorties = await depot.sortiesPerdues(
      boutiqueId: BOUTIQUE_TEST,
      debut: DateTime.utc(2026, 10, 15),
      fin: DateTime.utc(2026, 10, 22),
    );
    expect(sorties, isEmpty);
  });

  test("une autre boutique ne voit pas ces pertes", () async {
    await stock.enregistrerOperation(
      operationId: "perte-1",
      mouvements: [
        mouvement("p1", TypeDeMouvement.perte, -2, operation: "perte-1", motif: "Vol"),
      ],
    );
    final sorties = await depot.sortiesPerdues(
      boutiqueId: "autre-boutique",
      debut: DateTime.utc(2026, 10, 15),
      fin: DateTime.utc(2026, 10, 22),
    );
    expect(sorties, isEmpty);
  });

  test("un lot sans cout rend une sortie sans prix", () async {
    await (base.delete(base.coutsLots)..where((table) => table.lotId.equals("A"))).go();
    await stock.enregistrerOperation(
      operationId: "casse-1",
      mouvements: [
        mouvement("c1", TypeDeMouvement.casse, -1, operation: "casse-1", motif: "Cassé"),
      ],
    );
    final sorties = await depot.sortiesPerdues(
      boutiqueId: BOUTIQUE_TEST,
      debut: DateTime.utc(2026, 10, 15),
      fin: DateTime.utc(2026, 10, 22),
    );
    expect(sorties.first.coutUnitaire, isNull);
  });

  group("declarationsDePertes", () {
    final debut = DateTime.utc(2026, 10, 15);
    final fin = DateTime.utc(2026, 10, 22);

    Future<void> ajouterUtilisateur() async {
      await base.into(base.utilisateurs).insert(
            UtilisateursCompanion.insert(
              id: "u1",
              boutiqueId: BOUTIQUE_TEST,
              nom: "Awa Diop",
              role: Role.magasinier,
              creeLe: DateTime.utc(2026, 9, 1),
            ),
          );
    }

    test("donne le produit, le declarant, le motif et la valeur d'achat", () async {
      await ajouterUtilisateur();
      await stock.enregistrerOperation(
        operationId: "perte-1",
        mouvements: [
          mouvement("p1", TypeDeMouvement.perte, -2, operation: "perte-1", motif: "Périmé"),
        ],
      );
      final declarations = await depot.declarationsDePertes(
        boutiqueId: BOUTIQUE_TEST,
        debut: debut,
        fin: fin,
      );
      expect(declarations, hasLength(1));
      final declaration = declarations.single;
      expect(declaration.produitLibelle, "Lait en poudre 400 g");
      expect(declaration.declarantNom, "Awa Diop");
      expect(declaration.motif, "Périmé");
      expect(declaration.quantite, const Quantite(2));
      expect(declaration.valeurDAchat, const Montant(5000));
      expect(declaration.estValeurIncomplete, isFalse);
    });

    test("une declaration sur deux lots est regroupee et additionnee", () async {
      await ajouterUtilisateur();
      await ajouterLot(base, id: "B");
      await base.into(base.coutsLots).insert(
            CoutsLotsCompanion.insert(lotId: "B", coutUnitaire: 1000),
          );
      await stock.enregistrerOperation(
        operationId: "perte-2",
        mouvements: [
          mouvement("p1", TypeDeMouvement.perte, -2, operation: "perte-2", motif: "Vol"),
          MouvementDeStock.creer(
            id: "p2",
            boutiqueId: BOUTIQUE_TEST,
            emplacementId: EMPLACEMENT_TEST,
            declinaisonId: DECLINAISON_TEST,
            lotId: "B",
            type: TypeDeMouvement.perte,
            variation: const Quantite(-3),
            horodatage: DateTime.utc(2026, 10, 20, 9),
            utilisateurId: "u1",
            operationId: "perte-2",
            motif: "Vol",
          ).valeurOuNull!,
        ],
      );
      final declarations = await depot.declarationsDePertes(
        boutiqueId: BOUTIQUE_TEST,
        debut: debut,
        fin: fin,
      );
      expect(declarations, hasLength(1));
      expect(declarations.single.quantite, const Quantite(5));
      expect(declarations.single.valeurDAchat, const Montant(8000));
    });

    test("un lot sans cout rend une valeur inconnue et signalee", () async {
      await (base.delete(base.coutsLots)..where((table) => table.lotId.equals("A"))).go();
      await stock.enregistrerOperation(
        operationId: "casse-1",
        mouvements: [
          mouvement("c1", TypeDeMouvement.casse, -1, operation: "casse-1", motif: "Cassé"),
        ],
      );
      final declarations = await depot.declarationsDePertes(
        boutiqueId: BOUTIQUE_TEST,
        debut: debut,
        fin: fin,
      );
      expect(declarations.single.valeurDAchat, isNull);
      expect(declarations.single.estValeurIncomplete, isTrue);
      expect(declarations.single.declarantNom, "Utilisateur inconnu");
    });

    test("les plus recentes passent en premier, les receptions sont ignorees", () async {
      await stock.enregistrerOperation(
        operationId: "perte-a",
        mouvements: [
          mouvement(
            "pa",
            TypeDeMouvement.perte,
            -1,
            operation: "perte-a",
            motif: "Vol",
            horodatage: DateTime.utc(2026, 10, 18, 9),
          ),
        ],
      );
      await stock.enregistrerOperation(
        operationId: "don-b",
        mouvements: [
          mouvement(
            "pb",
            TypeDeMouvement.don,
            -1,
            operation: "don-b",
            motif: "Don",
            horodatage: DateTime.utc(2026, 10, 20, 9),
          ),
        ],
      );
      final declarations = await depot.declarationsDePertes(
        boutiqueId: BOUTIQUE_TEST,
        debut: debut,
        fin: fin,
      );
      expect(declarations.map((declaration) => declaration.operationId), ["don-b", "perte-a"]);
    });

    test("une autre boutique ne voit rien", () async {
      await stock.enregistrerOperation(
        operationId: "perte-1",
        mouvements: [
          mouvement("p1", TypeDeMouvement.perte, -2, operation: "perte-1", motif: "Vol"),
        ],
      );
      final declarations = await depot.declarationsDePertes(
        boutiqueId: "autre-boutique",
        debut: debut,
        fin: fin,
      );
      expect(declarations, isEmpty);
    });
  });
}
