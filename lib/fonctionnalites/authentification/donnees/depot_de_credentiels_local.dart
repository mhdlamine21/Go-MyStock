import "package:drift/drift.dart";

import "package:go_mystock/fonctionnalites/authentification/domaine/depots/depot_d_authentification.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/credentiel.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/temps/horloge.dart";

class DepotDeCredentielsLocal implements DepotDeCredentiels {
  DepotDeCredentielsLocal(this._base, this._horloge);

  final BaseLocale _base;
  final Horloge _horloge;

  @override
  Future<Credentiel?> trouver(String utilisateurId) async {
    final ligne = await (_base.select(_base.credentielsLocaux)
          ..where((table) => table.utilisateurId.equals(utilisateurId)))
        .getSingleOrNull();
    if (ligne == null) {
      return null;
    }
    return Credentiel(
      utilisateurId: ligne.utilisateurId,
      sel: ligne.sel,
      empreinte: ligne.empreinte,
      iterations: ligne.iterations,
      echecsConsecutifs: ligne.echecsConsecutifs,
      verrouilleJusqua: ligne.verrouilleJusqua?.toUtc(),
    );
  }

  @override
  Future<void> enregistrer(Credentiel credentiel) async {
    await _base.into(_base.credentielsLocaux).insertOnConflictUpdate(
          CredentielsLocauxCompanion.insert(
            utilisateurId: credentiel.utilisateurId,
            sel: credentiel.sel,
            empreinte: credentiel.empreinte,
            iterations: credentiel.iterations,
            echecsConsecutifs: Value(credentiel.echecsConsecutifs),
            verrouilleJusqua: Value(credentiel.verrouilleJusqua),
            modifieLe: _horloge.maintenant(),
          ),
        );
  }
}
