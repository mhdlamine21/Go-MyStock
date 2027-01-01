import "package:drift/drift.dart" show Value;
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/reglage_de_vente.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";

class DepotDeReglagesDeVente {
  DepotDeReglagesDeVente(this._base);

  final BaseLocale _base;

  Future<ReglageDeVente?> lire(String declinaisonId) async {
    final ligne = await (_base.select(_base.reglagesDeVente)
          ..where((table) => table.declinaisonId.equals(declinaisonId)))
        .getSingleOrNull();
    if (ligne == null) {
      return null;
    }
    return ReglageDeVente.depuisTexte(
      ligne.unites,
      ligne.unitePrix,
      aDateExpiration: ligne.aDateExpiration,
    );
  }

  Future<void> enregistrer(String declinaisonId, ReglageDeVente reglage) async {
    await _base.into(_base.reglagesDeVente).insertOnConflictUpdate(
          ReglagesDeVenteCompanion.insert(
            declinaisonId: declinaisonId,
            unites: reglage.unitesEnTexte,
            unitePrix: reglage.unitePrix.name,
            aDateExpiration: Value(reglage.aDateExpiration),
          ),
        );
  }
}

final fournisseurReglagesDeVente = Provider<DepotDeReglagesDeVente>((ref) {
  return DepotDeReglagesDeVente(ref.watch(fournisseurBaseLocale));
});
