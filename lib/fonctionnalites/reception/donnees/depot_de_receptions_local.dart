import "dart:convert";

import "package:drift/drift.dart";

import "package:go_mystock/fonctionnalites/reception/donnees/reception_json.dart";
import "package:go_mystock/fonctionnalites/reception/domaine/depots/depot_de_receptions.dart";
import "package:go_mystock/fonctionnalites/reception/domaine/entites/reception.dart";
import "package:go_mystock/fonctionnalites/stock/donnees/ecriture_des_mouvements.dart";
import "package:go_mystock/fonctionnalites/stock/donnees/mouvement_json.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/operation_en_attente.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/temps/horloge.dart";

class DepotDeReceptionsLocal implements DepotDeReceptions {
  DepotDeReceptionsLocal(this._base, this._horloge);

  final BaseLocale _base;
  final Horloge _horloge;

  @override
  Future<void> enregistrerReception(Reception reception) async {
    if (reception.lots.isEmpty || reception.mouvements.isEmpty) {
      throw ArgumentError("une reception contient au moins un lot et un mouvement");
    }
    for (final mouvement in reception.mouvements) {
      if (mouvement.operationId != reception.id) {
        throw ArgumentError("le mouvement ${mouvement.id} appartient a une autre operation");
      }
    }

    await _base.transaction(() async {
      final operationExistante = await (_base.select(_base.operationsEnAttente)
            ..where((table) => table.id.equals(reception.id)))
          .getSingleOrNull();
      if (operationExistante != null) {
        return;
      }

      // ordre impose par les cles etrangeres : lot, puis cout et mouvements qui le referencent
      for (final lot in reception.lots) {
        await _base.into(_base.lots).insert(
              LotsCompanion.insert(
                id: lot.id,
                declinaisonId: lot.declinaisonId,
                numeroDeLot: lot.numeroDeLot,
                dateDeReception: lot.dateDeReception.toUtc(),
                datePeremption: Value(lot.datePeremption?.formaterIso()),
              ),
              mode: InsertMode.insertOrIgnore,
            );
      }
      for (final entree in reception.coutsParLot.entries) {
        await _base.into(_base.coutsLots).insert(
              CoutsLotsCompanion.insert(lotId: entree.key, coutUnitaire: entree.value.francs),
              mode: InsertMode.insertOrIgnore,
            );
      }
      await insererMouvements(_base, reception.mouvements);

      final charge = jsonEncode({
        "reception": reception.versJson(),
        "mouvements": reception.mouvements.map((mouvement) => mouvement.versJson()).toList(),
      });
      await _base.into(_base.operationsEnAttente).insert(
            OperationsEnAttenteCompanion.insert(
              id: reception.id,
              typeDOperation: TypeDOperation.reception,
              chargeJson: charge,
              statut: StatutOperation.enAttente,
              creeLe: _horloge.maintenant(),
            ),
          );
    });
  }

  @override
  Future<int> nombreDeLotsDuJour({required String boutiqueId, required String prefixe}) async {
    final requete = _base.select(_base.lots).join([
      innerJoin(_base.declinaisons, _base.declinaisons.id.equalsExp(_base.lots.declinaisonId)),
      innerJoin(_base.produits, _base.produits.id.equalsExp(_base.declinaisons.produitId)),
    ])
      ..where(
        _base.produits.boutiqueId.equals(boutiqueId) &
            _base.lots.numeroDeLot.like("$prefixe%"),
      );
    final lignes = await requete.get();
    return lignes.length;
  }
}
