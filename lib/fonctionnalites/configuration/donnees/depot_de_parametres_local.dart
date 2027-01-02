import "dart:convert";

import "package:drift/drift.dart";

import "package:go_mystock/fonctionnalites/configuration/domaine/depots/depot_de_parametres.dart";
import "package:go_mystock/fonctionnalites/configuration/domaine/entites/parametres_de_boutique.dart";
import "package:go_mystock/noyau/constantes.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/operation_en_attente.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/identifiants/generateur_d_identifiants.dart";

class DepotDeParametresLocal implements DepotDeParametres {
  DepotDeParametresLocal(this._base, this._generateur);

  final BaseLocale _base;
  final GenerateurDIdentifiants _generateur;

  @override
  Future<ParametresDeBoutique?> lire(String boutiqueId) async {
    final boutique = await (_base.select(_base.boutiques)
          ..where((table) => table.id.equals(boutiqueId)))
        .getSingleOrNull();
    if (boutique == null) {
      return null;
    }
    final reglages = await (_base.select(_base.reglagesDeBoutique)
          ..where((table) => table.boutiqueId.equals(boutiqueId)))
        .getSingleOrNull();
    // sans reglage enregistre, la boutique garde le delai par defaut
    var delai = DELAI_INACTIVITE_PAR_DEFAUT;
    var remplirPrixAuto = true;
    var plafondCredit = 0;
    if (reglages != null) {
      delai = Duration(minutes: reglages.delaiDInactiviteEnMinutes);
      remplirPrixAuto = reglages.remplirPrixAutomatiquement;
      plafondCredit = reglages.plafondCreditParDefaut;
    }
    return ParametresDeBoutique(
      nomDeBoutique: boutique.nom,
      delaiDInactivite: delai,
      remplirPrixAutomatiquement: remplirPrixAuto,
      plafondCreditParDefaut: plafondCredit,
    );
  }

  @override
  Future<void> enregistrer({
    required String boutiqueId,
    required String nomDeBoutique,
    required int delaiDInactiviteEnMinutes,
    bool remplirPrixAutomatiquement = true,
    int plafondCreditParDefaut = 0,
    required DateTime modifieLe,
  }) async {
    await _base.transaction(() async {
      await (_base.update(_base.boutiques)..where((table) => table.id.equals(boutiqueId)))
          .write(BoutiquesCompanion(nom: Value(nomDeBoutique)));
      await _base.into(_base.reglagesDeBoutique).insertOnConflictUpdate(
            ReglagesDeBoutiqueCompanion.insert(
              boutiqueId: boutiqueId,
              delaiDInactiviteEnMinutes: delaiDInactiviteEnMinutes,
              remplirPrixAutomatiquement: Value(remplirPrixAutomatiquement),
              plafondCreditParDefaut: Value(plafondCreditParDefaut),
              modifieLe: modifieLe.toUtc(),
            ),
          );
      // seul le nom part au serveur : le delai de verrouillage reste propre a l'appareil
      await _base.into(_base.operationsEnAttente).insert(
            OperationsEnAttenteCompanion.insert(
              id: _generateur.suivant(),
              typeDOperation: TypeDOperation.parametres,
              chargeJson: jsonEncode({
                "nomDeBoutique": nomDeBoutique,
                "modifieLe": modifieLe.toUtc().toIso8601String(),
              }),
              statut: StatutOperation.enAttente,
              creeLe: modifieLe.toUtc(),
            ),
          );
    });
  }
}
