import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/fonctionnalites/stock/donnees/depot_de_stock_local.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/cas_d_usage/suivre_la_synchro.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/erreurs_de_synchro.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/operation_en_attente.dart";
import "package:go_mystock/fonctionnalites/synchronisation/donnees/file_d_attente_locale.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/erreurs_de_vente.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";

import "../../aide_base_en_memoire.dart";

void main() {
  late BaseLocale base;
  late FileDAttenteLocale file;
  late SuivreLaSynchro cas;
  final debut = DateTime.utc(2026, 10, 17, 9);

  Future<void> empiler(String operationId, int minutes) async {
    final depot = DepotDeStockLocal(base, HorlogeFixe(debut.add(Duration(minutes: minutes))));
    await depot.enregistrerOperation(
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

  Future<void> bloquer(String operationId) async {
    var moment = debut.add(const Duration(hours: 1));
    for (var essai = 0; essai < 3; essai++) {
      await file.enregistrerEchec(operationId: operationId, message: "refuse", maintenant: moment);
      moment = moment.add(const Duration(hours: 1));
    }
  }

  setUp(() async {
    base = creerBaseEnMemoire();
    await preparerCatalogue(base);
    await ajouterLot(base, id: "A");
    file = FileDAttenteLocale(base);
    cas = SuivreLaSynchro(fileDAttente: file);
  });

  tearDown(() async {
    await base.close();
  });

  group("SuivreLaSynchro", () {
    test("le gerant voit les compteurs par statut", () async {
      await empiler("op-1", 1);
      await empiler("op-2", 2);
      await empiler("op-3", 3);
      await bloquer("op-2");
      await bloquer("op-3");
      await file.abandonner("op-3");
      final resultat = await cas.consulter(role: Role.gerant);
      final vue = resultat.valeurOuNull!;
      expect(vue.nombreEnAttente, 1);
      expect(vue.nombreBloquees, 1);
      expect(vue.nombreAbandonnees, 1);
      expect(vue.estVide, isFalse);
    });

    test("le vendeur et le magasinier ne voient pas la file", () async {
      for (final role in [Role.vendeur, Role.magasinier]) {
        final resultat = await cas.consulter(role: role);
        expect(resultat.erreurOuNull, isA<PermissionRefusee>());
      }
    });

    test("relancer remet une operation bloquee dans la file", () async {
      await empiler("op-1", 1);
      await bloquer("op-1");
      final resultat = await cas.relancer(role: Role.gerant, operationId: "op-1");
      expect(resultat.estSucces, isTrue);
      expect((await file.trouver("op-1"))!.statut, StatutOperation.enAttente);
    });

    test("relancer refuse une operation qui n'est pas bloquee ou inconnue", () async {
      await empiler("op-1", 1);
      final enAttente = await cas.relancer(role: Role.gerant, operationId: "op-1");
      expect(enAttente.erreurOuNull, isA<OperationNonBloquee>());
      final inconnue = await cas.relancer(role: Role.gerant, operationId: "inconnue");
      expect(inconnue.erreurOuNull, isA<OperationIntrouvable>());
    });

    test("ecarter exige un motif et garde l'operation", () async {
      await empiler("op-1", 1);
      await bloquer("op-1");
      final sansMotif = await cas.ecarter(role: Role.gerant, operationId: "op-1", motif: "  ");
      expect(sansMotif.erreurOuNull, isA<MotifDEcartementRequis>());
      final resultat = await cas.ecarter(
        role: Role.gerant,
        operationId: "op-1",
        motif: "doublon",
      );
      expect(resultat.estSucces, isTrue);
      final operation = await file.trouver("op-1");
      expect(operation!.statut, StatutOperation.abandonnee);
      expect(operation.derniereErreur, contains("doublon"));
    });

    test("un vendeur ne peut ni relancer ni ecarter", () async {
      await empiler("op-1", 1);
      await bloquer("op-1");
      final relance = await cas.relancer(role: Role.vendeur, operationId: "op-1");
      expect(relance.erreurOuNull, isA<PermissionRefusee>());
      final ecartement = await cas.ecarter(
        role: Role.vendeur,
        operationId: "op-1",
        motif: "test",
      );
      expect(ecartement.erreurOuNull, isA<PermissionRefusee>());
      expect((await file.trouver("op-1"))!.statut, StatutOperation.bloquee);
    });
  });
}
