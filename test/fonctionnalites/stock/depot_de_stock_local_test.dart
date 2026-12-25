import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/services/allocateur_fefo.dart";
import "package:go_mystock/fonctionnalites/stock/donnees/depot_de_stock_local.dart";
import "package:go_mystock/fonctionnalites/synchronisation/donnees/file_d_attente_locale.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";
import "package:go_mystock/noyau/types/quantite.dart";

import "../../aide_base_en_memoire.dart";

void main() {
  late BaseLocale base;
  late DepotDeStockLocal depot;
  late FileDAttenteLocale file;

  setUp(() async {
    base = creerBaseEnMemoire();
    await preparerCatalogue(base);
    depot = DepotDeStockLocal(base, HorlogeFixe(DateTime.utc(2026, 10, 17, 9)));
    file = FileDAttenteLocale(base);
  });

  tearDown(() async {
    await base.close();
  });

  group("DepotDeStockLocal", () {
    test("un lot sans mouvement a un stock de zero", () async {
      await ajouterLot(base, id: "A", datePeremption: "2026-12-01");
      final lots = await depot.lotsDisponibles(DECLINAISON_TEST);
      expect(lots.length, 1);
      expect(lots.single.stock, Quantite.zero);
    });

    test("calcule le stock de chaque lot depuis le journal", () async {
      await ajouterLot(base, id: "A", datePeremption: "2026-12-01");
      await ajouterLot(base, id: "B", datePeremption: "2027-03-01");
      await depot.enregistrerOperation(
        operationId: "operation-1",
        mouvements: [
          creerMouvement(
            id: "m1",
            operationId: "operation-1",
            type: TypeDeMouvement.reception,
            variation: 10,
            lotId: "A",
          ),
          creerMouvement(
            id: "m2",
            operationId: "operation-1",
            type: TypeDeMouvement.reception,
            variation: 24,
            lotId: "B",
          ),
        ],
      );
      await depot.enregistrerOperation(
        operationId: "operation-2",
        mouvements: [
          creerMouvement(
            id: "m3",
            operationId: "operation-2",
            type: TypeDeMouvement.vente,
            variation: -3,
            lotId: "A",
          ),
        ],
      );
      final lots = await depot.lotsDisponibles(DECLINAISON_TEST);
      final stocks = {for (final lot in lots) lot.lot.id: lot.stock};
      expect(stocks["A"], const Quantite(7));
      expect(stocks["B"], const Quantite(24));
      expect(await depot.stockTotal(DECLINAISON_TEST), const Quantite(31));
    });

    test("retourne les lots dans l'ordre fefo avec la date de peremption relue", () async {
      await ajouterLot(base, id: "A", datePeremption: "2027-03-01");
      await ajouterLot(base, id: "B", datePeremption: "2026-12-01");
      await ajouterLot(base, id: "C");
      final lots = await depot.lotsDisponibles(DECLINAISON_TEST);
      expect(lots.map((lot) => lot.lot.id).toList(), ["B", "A", "C"]);
      expect(lots.first.lot.datePeremption, DateCalendaire(2026, 12, 1));
      expect(lots.last.lot.datePeremption, isNull);
    });

    test("rejouer la meme operation ne double ni le stock ni la file", () async {
      await ajouterLot(base, id: "A");
      final mouvements = [
        creerMouvement(
          id: "m1",
          operationId: "operation-1",
          type: TypeDeMouvement.reception,
          variation: 10,
          lotId: "A",
        ),
      ];
      await depot.enregistrerOperation(operationId: "operation-1", mouvements: mouvements);
      await depot.enregistrerOperation(operationId: "operation-1", mouvements: mouvements);
      expect(await depot.stockTotal(DECLINAISON_TEST), const Quantite(10));
      expect(await file.nombreEnAttente(), 1);
    });

    test("ecrit les mouvements et l'operation de synchro ensemble", () async {
      await ajouterLot(base, id: "A");
      await depot.enregistrerOperation(
        operationId: "operation-1",
        mouvements: [
          creerMouvement(
            id: "m1",
            operationId: "operation-1",
            type: TypeDeMouvement.reception,
            variation: 5,
            lotId: "A",
          ),
        ],
      );
      final operations = await file.prochainesOperations(
        maintenant: DateTime.utc(2026, 10, 17, 10),
        limite: 10,
      );
      expect(operations.length, 1);
      expect(operations.single.id, "operation-1");
      expect(operations.single.chargeJson, contains("\"variation\":5"));
    });

    test("refuse un mouvement d'une autre operation et n'ecrit rien", () async {
      await ajouterLot(base, id: "A");
      final intrus = creerMouvement(
        id: "m1",
        operationId: "operation-autre",
        type: TypeDeMouvement.reception,
        variation: 5,
        lotId: "A",
      );
      await expectLater(
        depot.enregistrerOperation(operationId: "operation-1", mouvements: [intrus]),
        throwsArgumentError,
      );
      expect(await depot.stockTotal(DECLINAISON_TEST), Quantite.zero);
      expect(await file.nombreEnAttente(), 0);
    });

    test("refuse une operation sans mouvement", () async {
      await expectLater(
        depot.enregistrerOperation(operationId: "operation-1", mouvements: const []),
        throwsArgumentError,
      );
    });

    test("annule toute l'operation si une ligne viole une contrainte", () async {
      await ajouterLot(base, id: "A");
      final valide = creerMouvement(
        id: "m1",
        operationId: "operation-1",
        type: TypeDeMouvement.reception,
        variation: 5,
        lotId: "A",
      );
      // boutique inconnue : la cle etrangere refuse la ligne
      final lotInexistant = creerMouvement(
        id: "m2",
        operationId: "operation-1",
        type: TypeDeMouvement.reception,
        variation: 5,
        lotId: "A",
        boutiqueId: "boutique-fantome",
      );
      await expectLater(
        depot.enregistrerOperation(
          operationId: "operation-1",
          mouvements: [valide, lotInexistant],
        ),
        throwsA(anything),
      );
      expect(await depot.stockTotal(DECLINAISON_TEST), Quantite.zero);
      expect(await file.nombreEnAttente(), 0);
    });
  });

  group("parcours complet : reception, fefo, vente", () {
    test("la vente consomme d'abord le lot qui expire le plus tot", () async {
      await ajouterLot(base, id: "A", datePeremption: "2027-03-01");
      await ajouterLot(base, id: "B", datePeremption: "2026-12-01");
      await depot.enregistrerOperation(
        operationId: "reception-1",
        mouvements: [
          creerMouvement(
            id: "r1",
            operationId: "reception-1",
            type: TypeDeMouvement.reception,
            variation: 10,
            lotId: "A",
          ),
          creerMouvement(
            id: "r2",
            operationId: "reception-1",
            type: TypeDeMouvement.reception,
            variation: 4,
            lotId: "B",
          ),
        ],
      );

      final lots = await depot.lotsDisponibles(DECLINAISON_TEST);
      final plan = AllocateurFefo.allouer(
        lots: lots,
        demandee: const Quantite(6),
        aujourdhui: DateCalendaire(2026, 10, 17),
      ).valeurOuNull!;
      expect(plan.lignes.map((ligne) => ligne.lotId).toList(), ["B", "A"]);

      var indice = 0;
      final mouvementsDeVente = plan.lignesAEnregistrer.map((ligne) {
        indice = indice + 1;
        return creerMouvement(
          id: "v$indice",
          operationId: "vente-1",
          type: TypeDeMouvement.vente,
          variation: -ligne.quantite.unites,
          lotId: ligne.lotId,
        );
      }).toList();
      await depot.enregistrerOperation(operationId: "vente-1", mouvements: mouvementsDeVente);

      final apres = await depot.lotsDisponibles(DECLINAISON_TEST);
      final stocks = {for (final lot in apres) lot.lot.id: lot.stock};
      expect(stocks["B"], Quantite.zero);
      expect(stocks["A"], const Quantite(8));
      expect(await depot.stockTotal(DECLINAISON_TEST), const Quantite(8));
    });

    test("une vente en depassement rend le stock du lot negatif sans etre refusee", () async {
      await ajouterLot(base, id: "A", datePeremption: "2026-12-01");
      await depot.enregistrerOperation(
        operationId: "reception-1",
        mouvements: [
          creerMouvement(
            id: "r1",
            operationId: "reception-1",
            type: TypeDeMouvement.reception,
            variation: 2,
            lotId: "A",
          ),
        ],
      );
      final lots = await depot.lotsDisponibles(DECLINAISON_TEST);
      final plan = AllocateurFefo.allouer(
        lots: lots,
        demandee: const Quantite(5),
        aujourdhui: DateCalendaire(2026, 10, 17),
      ).valeurOuNull!;
      expect(plan.aUnDepassement, isTrue);

      final ligne = plan.lignesAEnregistrer.single;
      await depot.enregistrerOperation(
        operationId: "vente-1",
        mouvements: [
          creerMouvement(
            id: "v1",
            operationId: "vente-1",
            type: TypeDeMouvement.vente,
            variation: -ligne.quantite.unites,
            lotId: ligne.lotId,
          ),
        ],
      );
      final apres = await depot.lotsDisponibles(DECLINAISON_TEST);
      expect(apres.single.stock, const Quantite(-3));
    });
  });
}
