import "dart:convert";

import "package:drift/drift.dart";

import "package:go_mystock/fonctionnalites/authentification/domaine/depots/depot_d_authentification.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/credentiel.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/utilisateur.dart";
import "package:go_mystock/fonctionnalites/authentification/donnees/utilisateur_json.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/operation_en_attente.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/identifiants/generateur_d_identifiants.dart";
import "package:go_mystock/noyau/temps/horloge.dart";

class DepotDUtilisateursLocal implements DepotDUtilisateurs {
  DepotDUtilisateursLocal(this._base, this._horloge, this._generateur);

  final BaseLocale _base;
  final Horloge _horloge;
  final GenerateurDIdentifiants _generateur;

  @override
  Future<Utilisateur?> trouver(String utilisateurId) async {
    final ligne = await (_base.select(_base.utilisateurs)
          ..where((table) => table.id.equals(utilisateurId)))
        .getSingleOrNull();
    if (ligne == null) {
      return null;
    }
    return _versEntite(ligne);
  }

  @override
  Future<List<Utilisateur>> listerActifs(String boutiqueId) async {
    final lignes = await (_base.select(_base.utilisateurs)
          ..where((table) => table.boutiqueId.equals(boutiqueId) & table.estActif.equals(true))
          ..orderBy([(table) => OrderingTerm.asc(table.nom)]))
        .get();
    return lignes.map(_versEntite).toList();
  }

  @override
  Future<List<Utilisateur>> listerTous(String boutiqueId) async {
    final lignes = await (_base.select(_base.utilisateurs)
          ..where((table) => table.boutiqueId.equals(boutiqueId))
          ..orderBy([(table) => OrderingTerm.asc(table.nom)]))
        .get();
    return lignes.map(_versEntite).toList();
  }

  @override
  Future<Set<String>> identifiantsSansCode(String boutiqueId) async {
    final utilisateurs = await (_base.select(_base.utilisateurs)
          ..where((table) => table.boutiqueId.equals(boutiqueId)))
        .get();
    final credentiels = await _base.select(_base.credentielsLocaux).get();
    final avecCode = credentiels.map((ligne) => ligne.utilisateurId).toSet();
    return {
      for (final utilisateur in utilisateurs)
        if (!avecCode.contains(utilisateur.id)) utilisateur.id,
    };
  }

  @override
  Future<void> creer({
    required Utilisateur utilisateur,
    required Credentiel credentiel,
    required DateTime creeLe,
  }) async {
    await _base.transaction(() async {
      await _base.into(_base.utilisateurs).insert(
            UtilisateursCompanion.insert(
              id: utilisateur.id,
              boutiqueId: utilisateur.boutiqueId,
              nom: utilisateur.nom,
              role: utilisateur.role,
              creeLe: creeLe.toUtc(),
              modifieLe: Value(creeLe.toUtc()),
              estActif: Value(utilisateur.estActif),
            ),
          );
      await _base.into(_base.credentielsLocaux).insert(
            CredentielsLocauxCompanion.insert(
              utilisateurId: credentiel.utilisateurId,
              sel: credentiel.sel,
              empreinte: credentiel.empreinte,
              iterations: credentiel.iterations,
              echecsConsecutifs: Value(credentiel.echecsConsecutifs),
              modifieLe: creeLe.toUtc(),
            ),
          );
      await _enfiler(utilisateur.id);
    });
  }

  @override
  Future<void> changerLeStatut({required String utilisateurId, required bool estActif}) async {
    await _base.transaction(() async {
      await (_base.update(_base.utilisateurs)..where((table) => table.id.equals(utilisateurId)))
          .write(
            UtilisateursCompanion(
              estActif: Value(estActif),
              modifieLe: Value(_horloge.maintenant().toUtc()),
            ),
          );
      await _enfiler(utilisateurId);
    });
  }

  // le compte part au serveur avec son etat complet, sans credentiel : le code reste sur l'appareil
  // appele dans la transaction du changement : donnees et operation sont ecrites ensemble
  Future<void> _enfiler(String utilisateurId) async {
    final ligne = await (_base.select(_base.utilisateurs)
          ..where((table) => table.id.equals(utilisateurId)))
        .getSingle();
    final charge = {
      "utilisateur": utilisateurVersJson(
        id: ligne.id,
        boutiqueId: ligne.boutiqueId,
        nom: ligne.nom,
        role: ligne.role.name,
        estActif: ligne.estActif,
        modifieLe: ligne.modifieLe,
      ),
    };
    await _base.into(_base.operationsEnAttente).insert(
          OperationsEnAttenteCompanion.insert(
            id: _generateur.suivant(),
            typeDOperation: TypeDOperation.utilisateur,
            chargeJson: jsonEncode(charge),
            statut: StatutOperation.enAttente,
            creeLe: _horloge.maintenant(),
          ),
        );
  }

  Utilisateur _versEntite(LigneUtilisateur ligne) {
    return Utilisateur(
      id: ligne.id,
      boutiqueId: ligne.boutiqueId,
      nom: ligne.nom,
      role: ligne.role,
      estActif: ligne.estActif,
    );
  }
}
