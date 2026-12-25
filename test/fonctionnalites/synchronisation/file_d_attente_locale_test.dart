import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/fonctionnalites/stock/donnees/depot_de_stock_local.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/operation_en_attente.dart";
import "package:go_mystock/fonctionnalites/synchronisation/donnees/file_d_attente_locale.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/temps/horloge.dart";

import "../../aide_base_en_memoire.dart";

void main() {
  late BaseLocale base;
  late FileDAttenteLocale file;
  final debut = DateTime.utc(2026, 10, 17, 9);

  Future<void> empilerOperation(String operationId, int minutes) async {
    final horloge = HorlogeFixe(debut.add(Duration(minutes: minutes)));
    final depotDatee = DepotDeStockLocal(base, horloge);
    await depotDatee.enregistrerOperation(
      operationId: operationId,
      mouvements: [
        creerMouvement(
          id: "mvt-$operationId",
          operationId: operationId,
          type: TypeDeMouvement.reception,
          variation: 1,
          lotId: "A",
        ),
      ],
    );
  }

  setUp(() async {
    base = creerBaseEnMemoire();
    await preparerCatalogue(base);
    await ajouterLot(base, id: "A");
    file = FileDAttenteLocale(base);
  });

  tearDown(() async {
    await base.close();
  });

  group("FileDAttenteLocale", () {
    test("sert les operations de la plus ancienne a la plus recente", () async {
      await empilerOperation("op-2", 5);
      await empilerOperation("op-1", 1);
      final operations = await file.prochainesOperations(
        maintenant: debut.add(const Duration(hours: 1)),
        limite: 10,
      );
      expect(operations.map((operation) => operation.id).toList(), ["op-1", "op-2"]);
    });

    test("respecte la limite demandee", () async {
      await empilerOperation("op-1", 1);
      await empilerOperation("op-2", 2);
      await empilerOperation("op-3", 3);
      final operations = await file.prochainesOperations(
        maintenant: debut.add(const Duration(hours: 1)),
        limite: 2,
      );
      expect(operations.length, 2);
    });

    test("une operation envoyee quitte la file", () async {
      await empilerOperation("op-1", 1);
      await file.marquerEnvoyee("op-1");
      expect(await file.nombreEnAttente(), 0);
      final operations = await file.prochainesOperations(
        maintenant: debut.add(const Duration(hours: 1)),
        limite: 10,
      );
      expect(operations, isEmpty);
    });

    test("un echec programme un nouvel essai plus tard", () async {
      await empilerOperation("op-1", 1);
      final moment = debut.add(const Duration(minutes: 10));
      await file.enregistrerEchec(operationId: "op-1", message: "reseau coupe", maintenant: moment);

      final tropTot = await file.prochainesOperations(
        maintenant: moment.add(const Duration(seconds: 10)),
        limite: 10,
      );
      expect(tropTot, isEmpty);

      final assezTard = await file.prochainesOperations(
        maintenant: moment.add(const Duration(seconds: 31)),
        limite: 10,
      );
      expect(assezTard.single.tentatives, 1);
      expect(assezTard.single.derniereErreur, "reseau coupe");
    });

    test("bloque l'operation au troisieme echec", () async {
      await empilerOperation("op-1", 1);
      var moment = debut.add(const Duration(hours: 1));
      for (var essai = 0; essai < 3; essai++) {
        await file.enregistrerEchec(
          operationId: "op-1",
          message: "erreur $essai",
          maintenant: moment,
        );
        moment = moment.add(const Duration(hours: 1));
      }
      final bloquees = await file.operationsBloquees();
      expect(bloquees.length, 1);
      expect(bloquees.single.tentatives, 3);
      expect(bloquees.single.estBloquee, isTrue);
      expect(await file.nombreEnAttente(), 0);
      final pretes = await file.prochainesOperations(maintenant: moment, limite: 10);
      expect(pretes, isEmpty);
    });

    test("reessayer remet une operation bloquee dans la file avec un compteur neuf", () async {
      await empilerOperation("op-1", 1);
      var moment = debut.add(const Duration(hours: 1));
      for (var essai = 0; essai < 3; essai++) {
        await file.enregistrerEchec(operationId: "op-1", message: "erreur", maintenant: moment);
        moment = moment.add(const Duration(hours: 1));
      }
      await file.reessayer("op-1");
      expect(await file.operationsBloquees(), isEmpty);
      final pretes = await file.prochainesOperations(maintenant: moment, limite: 10);
      expect(pretes.single.tentatives, 0);
      expect(pretes.single.derniereErreur, isNull);
    });

    test("abandonner garde l'operation dans l'historique mais hors de la file", () async {
      await empilerOperation("op-1", 1);
      var moment = debut.add(const Duration(hours: 1));
      for (var essai = 0; essai < 3; essai++) {
        await file.enregistrerEchec(operationId: "op-1", message: "erreur", maintenant: moment);
        moment = moment.add(const Duration(hours: 1));
      }
      await file.abandonner("op-1");
      expect(await file.operationsBloquees(), isEmpty);
      expect(await file.nombreEnAttente(), 0);
      final lignes = await base.select(base.operationsEnAttente).get();
      expect(lignes.single.id, "op-1");
    });

    test("reessayer et abandonner ignorent une operation qui n'est pas bloquee", () async {
      await empilerOperation("op-1", 1);
      await file.reessayer("op-1");
      await file.abandonner("op-1");
      expect(await file.nombreEnAttente(), 1);
    });

    test("un echec sur une operation inconnue ne fait rien", () async {
      await file.enregistrerEchec(operationId: "inconnue", message: "x", maintenant: debut);
      expect(await file.nombreEnAttente(), 0);
    });

    test("abandonner avec un motif le garde avec la derniere erreur", () async {
      await empilerOperation("op-1", 1);
      var moment = debut.add(const Duration(hours: 1));
      for (var essai = 0; essai < 3; essai++) {
        await file.enregistrerEchec(
          operationId: "op-1",
          message: "serveur refuse",
          maintenant: moment,
        );
        moment = moment.add(const Duration(hours: 1));
      }
      await file.abandonner("op-1", motif: "  doublon saisi a la main ");
      final operation = await file.trouver("op-1");
      expect(operation!.statut, StatutOperation.abandonnee);
      expect(operation.derniereErreur, contains("serveur refuse"));
      expect(operation.derniereErreur, contains("doublon saisi a la main"));
    });

    test("operationsASuivre exclut les envoyees et trie les recentes d'abord", () async {
      await empilerOperation("op-1", 1);
      await empilerOperation("op-2", 5);
      await empilerOperation("op-3", 9);
      await file.marquerEnvoyee("op-1");
      final operations = await file.operationsASuivre(limite: 10);
      expect(operations.map((operation) => operation.id), ["op-3", "op-2"]);
      final limitees = await file.operationsASuivre(limite: 1);
      expect(limitees.single.id, "op-3");
    });

    test("trouver rend null pour une operation inconnue", () async {
      expect(await file.trouver("inconnue"), isNull);
    });
  });
}
