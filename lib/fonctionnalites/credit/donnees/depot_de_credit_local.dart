import "package:drift/drift.dart";

import "package:go_mystock/fonctionnalites/credit/domaine/depots/depot_de_credit.dart";
import "package:go_mystock/fonctionnalites/credit/domaine/entites/client_credit.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/types/montant.dart";

class DepotDeCreditLocal implements DepotDeCredit {
  DepotDeCreditLocal(this._base);

  final BaseLocale _base;

  @override
  Future<void> enregistrerClient(ClientCredit client) async {
    await _base.into(_base.clients).insert(
          ClientsCompanion.insert(
            id: client.id,
            boutiqueId: client.boutiqueId,
            nom: client.nom,
            telephone: client.telephone,
            plafondCredit: Value(client.plafondCredit.francs),
            creeLe: client.creeLe.toUtc(),
          ),
        );
  }

  @override
  Future<ClientCredit?> trouverClient(String clientId) async {
    final ligne = await (_base.select(_base.clients)
          ..where((table) => table.id.equals(clientId)))
        .getSingleOrNull();
    if (ligne == null) {
      return null;
    }
    return _versClient(ligne);
  }

  @override
  Future<List<ClientCredit>> listerClients(String boutiqueId) async {
    final lignes = await (_base.select(_base.clients)
          ..where((table) => table.boutiqueId.equals(boutiqueId))
          ..orderBy([(table) => OrderingTerm.asc(table.nom)]))
        .get();
    return lignes.map(_versClient).toList();
  }

  @override
  Future<void> enregistrerDette(Dette dette) async {
    await _base.into(_base.dettes).insert(
          DettesCompanion.insert(
            id: dette.id,
            boutiqueId: dette.boutiqueId,
            clientId: dette.clientId,
            venteId: Value(dette.venteId),
            montantInitial: dette.montantInitial.francs,
            echeance: Value(dette.echeance?.toUtc()),
            statut: dette.statut,
            motifAnnulation: Value(dette.motifAnnulation),
            annuleePar: Value(dette.annuleePar),
            creeLe: dette.creeLe.toUtc(),
          ),
        );
  }

  @override
  Future<Dette?> trouverDette(String detteId) async {
    final ligne = await (_base.select(_base.dettes)
          ..where((table) => table.id.equals(detteId)))
        .getSingleOrNull();
    if (ligne == null) {
      return null;
    }
    return _versDette(ligne);
  }

  @override
  Future<List<Dette>> listerDettesDuClient(String clientId) async {
    final lignes = await (_base.select(_base.dettes)
          ..where((table) => table.clientId.equals(clientId))
          ..orderBy([(table) => OrderingTerm.desc(table.creeLe)]))
        .get();
    return lignes.map(_versDette).toList();
  }

  @override
  Future<List<Dette>> listerToutesLesDettes(String boutiqueId) async {
    final lignes = await (_base.select(_base.dettes)
          ..where((table) => table.boutiqueId.equals(boutiqueId))
          ..orderBy([(table) => OrderingTerm.desc(table.creeLe)]))
        .get();
    return lignes.map(_versDette).toList();
  }

  @override
  Future<void> enregistrerPaiement(PaiementDette paiement) async {
    await _base.into(_base.paiementsDette).insert(
          PaiementsDetteCompanion.insert(
            id: paiement.id,
            detteId: paiement.detteId,
            montant: paiement.montant.francs,
            modeDePaiement: paiement.modeDePaiement,
            utilisateurId: paiement.utilisateurId,
            creeLe: paiement.creeLe.toUtc(),
          ),
        );
  }

  @override
  Future<List<PaiementDette>> listerPaiements(String detteId) async {
    final lignes = await (_base.select(_base.paiementsDette)
          ..where((table) => table.detteId.equals(detteId))
          ..orderBy([(table) => OrderingTerm.desc(table.creeLe)]))
        .get();
    return lignes.map(_versPaiement).toList();
  }

  @override
  Future<void> annulerDette({
    required String detteId,
    required String motif,
    required String annuleePar,
  }) async {
    await (_base.update(_base.dettes)..where((table) => table.id.equals(detteId))).write(
      DettesCompanion(
        statut: const Value(StatutDeDette.annulee),
        motifAnnulation: Value(motif),
        annuleePar: Value(annuleePar),
      ),
    );
  }

  static ClientCredit _versClient(LigneClientCredit ligne) {
    return ClientCredit(
      id: ligne.id,
      boutiqueId: ligne.boutiqueId,
      nom: ligne.nom,
      telephone: ligne.telephone,
      plafondCredit: Montant(ligne.plafondCredit),
      creeLe: ligne.creeLe,
    );
  }

  static Dette _versDette(LigneDette ligne) {
    return Dette(
      id: ligne.id,
      boutiqueId: ligne.boutiqueId,
      clientId: ligne.clientId,
      venteId: ligne.venteId,
      montantInitial: Montant(ligne.montantInitial),
      echeance: ligne.echeance,
      statut: ligne.statut,
      motifAnnulation: ligne.motifAnnulation,
      annuleePar: ligne.annuleePar,
      creeLe: ligne.creeLe,
    );
  }

  static PaiementDette _versPaiement(LignePaiementDette ligne) {
    return PaiementDette(
      id: ligne.id,
      detteId: ligne.detteId,
      montant: Montant(ligne.montant),
      modeDePaiement: ligne.modeDePaiement,
      utilisateurId: ligne.utilisateurId,
      creeLe: ligne.creeLe,
    );
  }
}
