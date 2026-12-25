import "dart:convert";

import "package:drift/drift.dart";

import "package:go_mystock/fonctionnalites/stock/domaine/depots/depot_de_stock.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/lot.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/mouvement_de_stock.dart";
import "package:go_mystock/fonctionnalites/stock/donnees/ecriture_des_mouvements.dart";
import "package:go_mystock/fonctionnalites/stock/donnees/mouvement_json.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/operation_en_attente.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";
import "package:go_mystock/noyau/types/quantite.dart";

class DepotDeStockLocal implements DepotDeStock {
  DepotDeStockLocal(this._base, this._horloge);

  final BaseLocale _base;
  final Horloge _horloge;

  // le stock affiche est la somme des mouvements : un lot sans mouvement vaut zero
  static const String _REQUETE_LOTS_AVEC_STOCK = """
    SELECT
      l.id AS lot_id,
      l.declinaison_id AS declinaison_id,
      l.numero_de_lot AS numero_de_lot,
      l.date_de_reception AS date_de_reception,
      l.date_peremption AS date_peremption,
      COALESCE(SUM(m.variation), 0) AS stock
    FROM lots l
    LEFT JOIN mouvements_de_stock m ON m.lot_id = l.id
    WHERE l.declinaison_id = ?
    GROUP BY l.id
    ORDER BY l.date_peremption IS NULL, l.date_peremption, l.date_de_reception, l.id
  """;

  static const String _REQUETE_STOCK_TOTAL = """
    SELECT COALESCE(SUM(variation), 0) AS total
    FROM mouvements_de_stock
    WHERE declinaison_id = ?
  """;

  @override
  Future<void> enregistrerOperation({
    required String operationId,
    required List<MouvementDeStock> mouvements,
  }) async {
    if (mouvements.isEmpty) {
      throw ArgumentError("une operation contient au moins un mouvement");
    }
    for (final mouvement in mouvements) {
      if (mouvement.operationId != operationId) {
        throw ArgumentError("le mouvement ${mouvement.id} appartient a une autre operation");
      }
    }

    await _base.transaction(() async {
      final operationExistante = await (_base.select(_base.operationsEnAttente)
            ..where((table) => table.id.equals(operationId)))
          .getSingleOrNull();
      if (operationExistante != null) {
        return;
      }

      await insererMouvements(_base, mouvements);

      final charge = jsonEncode(mouvements.map((mouvement) => mouvement.versJson()).toList());
      await _base.into(_base.operationsEnAttente).insert(
            OperationsEnAttenteCompanion.insert(
              id: operationId,
              typeDOperation: TypeDOperation.mouvementsDeStock,
              chargeJson: charge,
              statut: StatutOperation.enAttente,
              creeLe: _horloge.maintenant(),
            ),
          );
    });
  }

  @override
  Future<List<LotDisponible>> lotsDisponibles(String declinaisonId) async {
    final lignes = await _base.customSelect(
      _REQUETE_LOTS_AVEC_STOCK,
      variables: [Variable.withString(declinaisonId)],
      readsFrom: {_base.lots, _base.mouvementsDeStock},
    ).get();

    final lots = <LotDisponible>[];
    for (final ligne in lignes) {
      final textePeremption = ligne.read<String?>("date_peremption");
      DateCalendaire? datePeremption;
      if (textePeremption != null) {
        datePeremption = DateCalendaire.analyser(textePeremption).valeurOuNull;
      }
      final lot = Lot(
        id: ligne.read<String>("lot_id"),
        declinaisonId: ligne.read<String>("declinaison_id"),
        numeroDeLot: ligne.read<String>("numero_de_lot"),
        dateDeReception: DateTime.parse(ligne.read<String>("date_de_reception")).toUtc(),
        datePeremption: datePeremption,
      );
      lots.add(LotDisponible(lot: lot, stock: Quantite(ligne.read<int>("stock"))));
    }
    return lots;
  }

  @override
  Future<Quantite> stockTotal(String declinaisonId) async {
    final ligne = await _base.customSelect(
      _REQUETE_STOCK_TOTAL,
      variables: [Variable.withString(declinaisonId)],
      readsFrom: {_base.mouvementsDeStock},
    ).getSingle();
    return Quantite(ligne.read<int>("total"));
  }
}
