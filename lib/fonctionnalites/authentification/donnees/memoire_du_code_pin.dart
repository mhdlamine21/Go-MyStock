import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";

class MemoireDuCodePin {
  MemoireDuCodePin(this._base);

  final BaseLocale _base;

  Future<int?> longueur(String utilisateurId) async {
    final ligne = await (_base.select(_base.longueursDePin)
          ..where((table) => table.utilisateurId.equals(utilisateurId)))
        .getSingleOrNull();
    final sel = await _selActuel(utilisateurId);
    if (ligne == null || ligne.sel != sel) {
      return null;
    }
    return ligne.longueur;
  }

  Future<void> retenir(String utilisateurId, int longueur) async {
    final sel = await _selActuel(utilisateurId);
    if (sel == null) {
      return;
    }
    await _base.into(_base.longueursDePin).insertOnConflictUpdate(
          LongueursDePinCompanion.insert(
            utilisateurId: utilisateurId,
            sel: sel,
            longueur: longueur,
          ),
        );
  }

  Future<String?> _selActuel(String utilisateurId) async {
    final credentiel = await (_base.select(_base.credentielsLocaux)
          ..where((table) => table.utilisateurId.equals(utilisateurId)))
        .getSingleOrNull();
    return credentiel?.sel;
  }
}

final fournisseurMemoireDuCodePin = Provider<MemoireDuCodePin>((ref) {
  return MemoireDuCodePin(ref.watch(fournisseurBaseLocale));
});
