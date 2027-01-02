import "package:cloud_firestore/cloud_firestore.dart";
import "package:meta/meta.dart";

import "package:go_mystock/noyau/securite/role.dart";

@immutable
final class SauvegardeBoutique {
  const SauvegardeBoutique({
    this.produits = const [],
    this.declinaisons = const [],
    this.lots = const [],
    this.coutsLots = const [],
    this.ventes = const [],
    this.clients = const [],
    this.dettes = const [],
    this.paiementsDette = const [],
  });

  final List<Map<String, Object?>> produits;
  final List<Map<String, Object?>> declinaisons;
  final List<Map<String, Object?>> lots;
  final List<Map<String, Object?>> coutsLots;
  final List<Map<String, Object?>> ventes;
  final List<Map<String, Object?>> clients;
  final List<Map<String, Object?>> dettes;
  final List<Map<String, Object?>> paiementsDette;

  int get totalDocuments =>
      produits.length +
      declinaisons.length +
      lots.length +
      coutsLots.length +
      ventes.length +
      clients.length +
      dettes.length +
      paiementsDette.length;
}

// abstraction testable sans reseau pour sauvegarder et restaurer les collections de la boutique
abstract interface class StockageSauvegardeFirestore {
  Future<void> ecrireDansCollection({
    required String boutiqueId,
    required String collection,
    required List<Map<String, Object?>> documents,
  });

  Future<List<Map<String, Object?>>> lireCollection({
    required String boutiqueId,
    required String collection,
  });
}

class StockageCloudFirestore implements StockageSauvegardeFirestore {
  StockageCloudFirestore(this._firestore);

  final FirebaseFirestore _firestore;

  @override
  Future<void> ecrireDansCollection({
    required String boutiqueId,
    required String collection,
    required List<Map<String, Object?>> documents,
  }) async {
    if (documents.isEmpty) {
      return;
    }
    final lot = _firestore.batch();
    final refCollection = _firestore
        .collection("boutiques")
        .doc(boutiqueId)
        .collection(collection);
    final immuable = collection == "paiements_dette";
    for (final document in documents) {
      final id = document["id"] as String?;
      if (id == null || id.isEmpty) {
        continue;
      }
      final refDoc = refCollection.doc(id);
      if (immuable) {
        final existant = await refDoc.get();
        if (existant.exists) {
          continue;
        }
        lot.set(refDoc, document);
      } else {
        lot.set(refDoc, document, SetOptions(merge: true));
      }
    }
    await lot.commit();
  }

  @override
  Future<List<Map<String, Object?>>> lireCollection({
    required String boutiqueId,
    required String collection,
  }) async {
    final capture = await _firestore
        .collection("boutiques")
        .doc(boutiqueId)
        .collection(collection)
        .get();
    return capture.docs.map((doc) => Map<String, Object?>.from(doc.data())).toList();
  }
}

// ecrit directement dans boutiques/{id}/<collection> (corrige le point releve en relecture PR #5)
// et permet de restaurer toute la boutique sur un telephone neuf selon le role
class ServiceSauvegardeEtRestaurationFirestore {
  ServiceSauvegardeEtRestaurationFirestore(this._stockage);

  final StockageSauvegardeFirestore _stockage;

  Future<void> sauvegarder({
    required String boutiqueId,
    required Role role,
    required SauvegardeBoutique donnees,
  }) async {
    // les regles Firestore reservent l'ecriture du catalogue, des lots et des couts
    // au gerant et au magasinier
    if (role == Role.gerant || role == Role.magasinier) {
      await _stockage.ecrireDansCollection(
        boutiqueId: boutiqueId,
        collection: "produits",
        documents: donnees.produits,
      );
      await _stockage.ecrireDansCollection(
        boutiqueId: boutiqueId,
        collection: "declinaisons",
        documents: donnees.declinaisons,
      );
      await _stockage.ecrireDansCollection(
        boutiqueId: boutiqueId,
        collection: "lots",
        documents: donnees.lots,
      );
      await _stockage.ecrireDansCollection(
        boutiqueId: boutiqueId,
        collection: "couts_lots",
        documents: donnees.coutsLots,
      );
    }
    if (role == Role.gerant) {
      await _stockage.ecrireDansCollection(
        boutiqueId: boutiqueId,
        collection: "ventes",
        documents: donnees.ventes,
      );
      await _stockage.ecrireDansCollection(
        boutiqueId: boutiqueId,
        collection: "dettes",
        documents: donnees.dettes,
      );
    }
    if (role == Role.gerant || role == Role.vendeur) {
      await _stockage.ecrireDansCollection(
        boutiqueId: boutiqueId,
        collection: "clients",
        documents: donnees.clients,
      );
    }
    await _stockage.ecrireDansCollection(
      boutiqueId: boutiqueId,
      collection: "paiements_dette",
      documents: donnees.paiementsDette,
    );
  }

  Future<SauvegardeBoutique> restaurer({
    required String boutiqueId,
    required Role role,
  }) async {
    final produits = await _stockage.lireCollection(
      boutiqueId: boutiqueId,
      collection: "produits",
    );
    final declinaisons = await _stockage.lireCollection(
      boutiqueId: boutiqueId,
      collection: "declinaisons",
    );
    final lots = await _stockage.lireCollection(
      boutiqueId: boutiqueId,
      collection: "lots",
    );
    var coutsLots = const <Map<String, Object?>>[];
    if (role != Role.vendeur) {
      coutsLots = await _stockage.lireCollection(
        boutiqueId: boutiqueId,
        collection: "couts_lots",
      );
    }
    final ventes = await _stockage.lireCollection(
      boutiqueId: boutiqueId,
      collection: "ventes",
    );
    final clients = await _stockage.lireCollection(
      boutiqueId: boutiqueId,
      collection: "clients",
    );
    final dettes = await _stockage.lireCollection(
      boutiqueId: boutiqueId,
      collection: "dettes",
    );
    final paiementsDette = await _stockage.lireCollection(
      boutiqueId: boutiqueId,
      collection: "paiements_dette",
    );

    return SauvegardeBoutique(
      produits: produits,
      declinaisons: declinaisons,
      lots: lots,
      coutsLots: coutsLots,
      ventes: ventes,
      clients: clients,
      dettes: dettes,
      paiementsDette: paiementsDette,
    );
  }
}
