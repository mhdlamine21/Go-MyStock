import "package:drift/drift.dart";

import "package:go_mystock/fonctionnalites/stock/domaine/entites/mouvement_de_stock.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";

// partage par tous les depots qui ecrivent des mouvements dans leur propre transaction
// insertOrIgnore : rejouer un mouvement deja ecrit ne change rien
Future<void> insererMouvements(BaseLocale base, List<MouvementDeStock> mouvements) async {
  for (final mouvement in mouvements) {
    await base
        .into(base.mouvementsDeStock)
        .insert(versLigneMouvement(mouvement), mode: InsertMode.insertOrIgnore);
  }
}

MouvementsDeStockCompanion versLigneMouvement(MouvementDeStock mouvement) {
  return MouvementsDeStockCompanion.insert(
    id: mouvement.id,
    boutiqueId: mouvement.boutiqueId,
    emplacementId: mouvement.emplacementId,
    declinaisonId: mouvement.declinaisonId,
    lotId: Value(mouvement.lotId),
    typeDeMouvement: mouvement.type,
    variation: mouvement.variation.unites,
    horodatage: mouvement.horodatage.toUtc(),
    utilisateurId: mouvement.utilisateurId,
    operationId: mouvement.operationId,
    motif: Value(mouvement.motif),
  );
}
