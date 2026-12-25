import "package:drift/drift.dart";

import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/file_d_attente.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/operation_en_attente.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/services/politique_de_reessai.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";

class FileDAttenteLocale implements FileDAttente {
  FileDAttenteLocale(this._base);

  final BaseLocale _base;

  @override
  Future<List<OperationEnAttente>> prochainesOperations({
    required DateTime maintenant,
    required int limite,
  }) async {
    final instant = maintenant.toUtc();
    final requete = _base.select(_base.operationsEnAttente)
      ..where((table) => table.statut.equalsValue(StatutOperation.enAttente))
      ..where((table) {
        final estSansDelai = table.prochainEssaiLe.isNull();
        final estEchu = table.prochainEssaiLe.isSmallerOrEqualValue(instant);
        return estSansDelai | estEchu;
      })
      ..orderBy([
        (table) => OrderingTerm.asc(table.creeLe),
        (table) => OrderingTerm.asc(table.id),
      ])
      ..limit(limite);
    final lignes = await requete.get();
    return lignes.map(_versOperation).toList();
  }

  @override
  Future<void> marquerEnvoyee(String operationId) async {
    await (_base.update(_base.operationsEnAttente)
          ..where((table) => table.id.equals(operationId)))
        .write(
      const OperationsEnAttenteCompanion(
        statut: Value(StatutOperation.envoyee),
        prochainEssaiLe: Value(null),
        derniereErreur: Value(null),
      ),
    );
  }

  @override
  Future<void> enregistrerEchec({
    required String operationId,
    required String message,
    required DateTime maintenant,
  }) async {
    await _base.transaction(() async {
      final ligne = await _chercher(operationId);
      if (ligne == null) {
        return;
      }
      if (ligne.statut != StatutOperation.enAttente) {
        return;
      }
      final tentatives = ligne.tentatives + 1;
      final statut = PolitiqueDeReessai.statutApresEchec(tentatives);
      DateTime? prochainEssai;
      if (statut == StatutOperation.enAttente) {
        prochainEssai = maintenant.toUtc().add(PolitiqueDeReessai.delaiApres(tentatives));
      }
      await (_base.update(_base.operationsEnAttente)
            ..where((table) => table.id.equals(operationId)))
          .write(
        OperationsEnAttenteCompanion(
          statut: Value(statut),
          tentatives: Value(tentatives),
          derniereErreur: Value(message),
          prochainEssaiLe: Value(prochainEssai),
        ),
      );
    });
  }

  @override
  Future<void> bloquer({required String operationId, required String message}) async {
    await _base.transaction(() async {
      final ligne = await _chercher(operationId);
      if (ligne == null) {
        return;
      }
      if (ligne.statut != StatutOperation.enAttente) {
        return;
      }
      await (_base.update(_base.operationsEnAttente)
            ..where((table) => table.id.equals(operationId)))
          .write(
        OperationsEnAttenteCompanion(
          statut: const Value(StatutOperation.bloquee),
          tentatives: Value(ligne.tentatives + 1),
          derniereErreur: Value(message),
          prochainEssaiLe: const Value(null),
        ),
      );
    });
  }

  @override
  Future<List<OperationEnAttente>> operationsBloquees() async {
    final requete = _base.select(_base.operationsEnAttente)
      ..where((table) => table.statut.equalsValue(StatutOperation.bloquee))
      ..orderBy([(table) => OrderingTerm.asc(table.creeLe)]);
    final lignes = await requete.get();
    return lignes.map(_versOperation).toList();
  }

  @override
  Future<void> reessayer(String operationId) async {
    await _base.transaction(() async {
      final ligne = await _chercher(operationId);
      if (ligne == null) {
        return;
      }
      if (ligne.statut != StatutOperation.bloquee) {
        return;
      }
      await (_base.update(_base.operationsEnAttente)
            ..where((table) => table.id.equals(operationId)))
          .write(
        const OperationsEnAttenteCompanion(
          statut: Value(StatutOperation.enAttente),
          tentatives: Value(0),
          derniereErreur: Value(null),
          prochainEssaiLe: Value(null),
        ),
      );
    });
  }

  @override
  Future<void> abandonner(String operationId, {String? motif}) async {
    await _base.transaction(() async {
      final ligne = await _chercher(operationId);
      if (ligne == null) {
        return;
      }
      if (ligne.statut != StatutOperation.bloquee) {
        return;
      }
      var erreur = ligne.derniereErreur;
      final motifNettoye = motif?.trim();
      if (motifNettoye != null && motifNettoye.isNotEmpty) {
        final avant = erreur ?? "Opération bloquée";
        erreur = "$avant | Écartée par le gérant : $motifNettoye";
      }
      await (_base.update(_base.operationsEnAttente)
            ..where((table) => table.id.equals(operationId)))
          .write(
        OperationsEnAttenteCompanion(
          statut: const Value(StatutOperation.abandonnee),
          derniereErreur: Value(erreur),
        ),
      );
    });
  }

  @override
  Future<OperationEnAttente?> trouver(String operationId) async {
    final ligne = await _chercher(operationId);
    if (ligne == null) {
      return null;
    }
    return _versOperation(ligne);
  }

  @override
  Future<List<OperationEnAttente>> operationsASuivre({required int limite}) async {
    final requete = _base.select(_base.operationsEnAttente)
      ..where((table) => table.statut.equalsValue(StatutOperation.envoyee).not())
      ..orderBy([
        (table) => OrderingTerm.desc(table.creeLe),
        (table) => OrderingTerm.desc(table.id),
      ])
      ..limit(limite);
    final lignes = await requete.get();
    return lignes.map(_versOperation).toList();
  }

  @override
  Future<int> nombreEnAttente() async {
    final nombre = _base.operationsEnAttente.id.count();
    final requete = _base.selectOnly(_base.operationsEnAttente)
      ..addColumns([nombre])
      ..where(_base.operationsEnAttente.statut.equalsValue(StatutOperation.enAttente));
    final ligne = await requete.getSingle();
    return ligne.read(nombre) ?? 0;
  }

  Future<LigneOperation?> _chercher(String operationId) {
    return (_base.select(_base.operationsEnAttente)
          ..where((table) => table.id.equals(operationId)))
        .getSingleOrNull();
  }

  OperationEnAttente _versOperation(LigneOperation ligne) {
    return OperationEnAttente(
      id: ligne.id,
      typeDOperation: ligne.typeDOperation,
      chargeJson: ligne.chargeJson,
      statut: ligne.statut,
      tentatives: ligne.tentatives,
      creeLe: ligne.creeLe.toUtc(),
      derniereErreur: ligne.derniereErreur,
      prochainEssaiLe: ligne.prochainEssaiLe?.toUtc(),
    );
  }
}
