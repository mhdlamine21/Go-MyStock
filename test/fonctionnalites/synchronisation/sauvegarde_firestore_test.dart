import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/synchronisation/donnees/sauvegarde_et_restauration_firestore.dart";
import "package:go_mystock/noyau/securite/role.dart";

class _MemoireFirestore implements StockageSauvegardeFirestore {
  // boutiqueId -> collection -> id -> document
  final Map<String, Map<String, Map<String, Map<String, Object?>>>> base = {};

  @override
  Future<void> ecrireDansCollection({
    required String boutiqueId,
    required String collection,
    required List<Map<String, Object?>> documents,
  }) async {
    final col = base
        .putIfAbsent(boutiqueId, () => {})
        .putIfAbsent(collection, () => {});
    for (final doc in documents) {
      final id = doc["id"] as String?;
      if (id != null && id.isNotEmpty) {
        col[id] = Map<String, Object?>.from(doc);
      }
    }
  }

  @override
  Future<List<Map<String, Object?>>> lireCollection({
    required String boutiqueId,
    required String collection,
  }) async {
    final col = base[boutiqueId]?[collection];
    if (col == null) {
      return const [];
    }
    return col.values.map((doc) => Map<String, Object?>.from(doc)).toList();
  }
}

void main() {
  test("sauvegarde puis restaure toute la boutique pour le gerant", () async {
    final memoire = _MemoireFirestore();
    final service = ServiceSauvegardeEtRestaurationFirestore(memoire);

    const sauvegarde = SauvegardeBoutique(
      produits: [{"id": "p-1", "nom": "Riz 50kg"}],
      declinaisons: [{"id": "d-1", "produitId": "p-1", "prixDeVente": 22000}],
      lots: [{"id": "l-1", "declinaisonId": "d-1"}],
      coutsLots: [{"id": "l-1", "coutUnitaire": 19000}],
      ventes: [{"id": "v-1", "total": 22000}],
      clients: [{"id": "c-1", "nom": "Awa Fall"}],
      dettes: [{"id": "dt-1", "clientId": "c-1", "montantInitial": 5000}],
      paiementsDette: [{"id": "pd-1", "detteId": "dt-1", "montant": 2000}],
    );

    await service.sauvegarder(boutiqueId: "boutique-1", role: Role.gerant, donnees: sauvegarde);
    final restauree = await service.restaurer(boutiqueId: "boutique-1", role: Role.gerant);

    expect(restauree.produits.single["nom"], "Riz 50kg");
    expect(restauree.declinaisons.length, 1);
    expect(restauree.lots.length, 1);
    expect(restauree.coutsLots.single["coutUnitaire"], 19000);
    expect(restauree.ventes.length, 1);
    expect(restauree.clients.single["nom"], "Awa Fall");
    expect(restauree.dettes.length, 1);
    expect(restauree.paiementsDette.length, 1);
    expect(restauree.totalDocuments, 8);
  });

  test("isolation stricte entre deux boutiques", () async {
    final memoire = _MemoireFirestore();
    final service = ServiceSauvegardeEtRestaurationFirestore(memoire);

    await service.sauvegarder(
      boutiqueId: "boutique-A",
      role: Role.gerant,
      donnees: const SauvegardeBoutique(produits: [{"id": "p-A", "nom": "Huile A"}]),
    );
    await service.sauvegarder(
      boutiqueId: "boutique-B",
      role: Role.gerant,
      donnees: const SauvegardeBoutique(produits: [{"id": "p-B", "nom": "Sucre B"}]),
    );

    final restaureeA = await service.restaurer(boutiqueId: "boutique-A", role: Role.gerant);
    expect(restaureeA.produits.length, 1);
    expect(restaureeA.produits.single["nom"], "Huile A");
  });

  test("le vendeur n'ecrit ni ne lit jamais couts_lots", () async {
    final memoire = _MemoireFirestore();
    final service = ServiceSauvegardeEtRestaurationFirestore(memoire);

    await service.sauvegarder(
      boutiqueId: "boutique-1",
      role: Role.gerant,
      donnees: const SauvegardeBoutique(
        produits: [{"id": "p-1", "nom": "Lait"}],
        coutsLots: [{"id": "l-1", "coutUnitaire": 2500}],
      ),
    );

    final restaureeVendeur = await service.restaurer(boutiqueId: "boutique-1", role: Role.vendeur);
    expect(restaureeVendeur.produits.length, 1);
    expect(restaureeVendeur.coutsLots, isEmpty);

    await service.sauvegarder(
      boutiqueId: "boutique-1",
      role: Role.vendeur,
      donnees: const SauvegardeBoutique(
        coutsLots: [{"id": "l-2", "coutUnitaire": 999}],
      ),
    );
    expect(memoire.base["boutique-1"]?["couts_lots"]?.containsKey("l-2"), isFalse);
  });
}
