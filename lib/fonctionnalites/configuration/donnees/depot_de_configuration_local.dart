import "package:drift/drift.dart";

import "package:go_mystock/fonctionnalites/authentification/domaine/entites/credentiel.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/utilisateur.dart";
import "package:go_mystock/fonctionnalites/configuration/domaine/depots/depot_de_configuration.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";

class DepotDeConfigurationLocal implements DepotDeConfiguration {
  DepotDeConfigurationLocal(this._base);

  final BaseLocale _base;

  @override
  Future<String?> boutiqueLocale() async {
    final lignes = await (_base.select(_base.boutiques)
          ..orderBy([(table) => OrderingTerm.asc(table.creeLe)])
          ..limit(1))
        .get();
    if (lignes.isEmpty) {
      return null;
    }
    return lignes.first.id;
  }

  @override
  Future<String?> emplacementPrincipal(String boutiqueId) async {
    final lignes = await (_base.select(_base.emplacements)
          ..where((table) => table.boutiqueId.equals(boutiqueId))
          ..orderBy([(table) => OrderingTerm.asc(table.id)])
          ..limit(1))
        .get();
    if (lignes.isEmpty) {
      return null;
    }
    return lignes.first.id;
  }

  @override
  Future<void> initialiser({
    required String boutiqueId,
    required String nomDeBoutique,
    required String emplacementId,
    required String nomDEmplacement,
    required Utilisateur gerant,
    required Credentiel credentiel,
    required DateTime creeLe,
  }) async {
    await _base.transaction(() async {
      await _base.into(_base.boutiques).insert(
            BoutiquesCompanion.insert(id: boutiqueId, nom: nomDeBoutique, creeLe: creeLe),
          );
      await _base.into(_base.emplacements).insert(
            EmplacementsCompanion.insert(
              id: emplacementId,
              boutiqueId: boutiqueId,
              nom: nomDEmplacement,
            ),
          );
      await _base.into(_base.utilisateurs).insert(
            UtilisateursCompanion.insert(
              id: gerant.id,
              boutiqueId: boutiqueId,
              nom: gerant.nom,
              role: gerant.role,
              creeLe: creeLe,
              modifieLe: Value(creeLe),
            ),
          );
      await _base.into(_base.credentielsLocaux).insert(
            CredentielsLocauxCompanion.insert(
              utilisateurId: credentiel.utilisateurId,
              sel: credentiel.sel,
              empreinte: credentiel.empreinte,
              iterations: credentiel.iterations,
              modifieLe: creeLe,
            ),
          );
    });
  }
}
