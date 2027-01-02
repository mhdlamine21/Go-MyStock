import "package:cloud_firestore/cloud_firestore.dart";
import "package:meta/meta.dart";

import "package:go_mystock/noyau/securite/role.dart";

// sauvegarde complete d'une boutique : aucune donnee secrete (PIN, biometrie) ni photo locale
@immutable
final class SauvegardeBoutique {
  const SauvegardeBoutique({
    this.boutiques = const [],
    this.emplacements = const [],
    this.reglages = const [],
    this.utilisateurs = const [],
    this.produits = const [],
    this.declinaisons = const [],
    this.reglagesVente = const [],
    this.conditionnements = const [],
    this.historiquePrix = const [],
    this.lots = const [],
    this.coutsLots = const [],
    this.mouvements = const [],
    this.ventes = const [],
    this.lignesDeVente = const [],
    this.clotures = const [],
    this.clients = const [],
    this.dettes = const [],
    this.paiementsDette = const [],
    this.planningsInventaire = const [],
    this.sessionsInventaire = const [],
    this.lignesInventaire = const [],
  });

  final List<Map<String, Object?>> boutiques;
  final List<Map<String, Object?>> emplacements;
  final List<Map<String, Object?>> reglages;
  final List<Map<String, Object?>> utilisateurs;
  final List<Map<String, Object?>> produits;
  final List<Map<String, Object?>> declinaisons;
  final List<Map<String, Object?>> reglagesVente;
  final List<Map<String, Object?>> conditionnements;
  final List<Map<String, Object?>> historiquePrix;
  final List<Map<String, Object?>> lots;
  final List<Map<String, Object?>> coutsLots;
  final List<Map<String, Object?>> mouvements;
  final List<Map<String, Object?>> ventes;
  final List<Map<String, Object?>> lignesDeVente;
  final List<Map<String, Object?>> clotures;
  final List<Map<String, Object?>> clients;
  final List<Map<String, Object?>> dettes;
  final List<Map<String, Object?>> paiementsDette;
  final List<Map<String, Object?>> planningsInventaire;
  final List<Map<String, Object?>> sessionsInventaire;
  final List<Map<String, Object?>> lignesInventaire;

  int get totalDocuments =>
      boutiques.length +
      emplacements.length +
      reglages.length +
      utilisateurs.length +
      produits.length +
      declinaisons.length +
      reglagesVente.length +
      conditionnements.length +
      historiquePrix.length +
      lots.length +
      coutsLots.length +
      mouvements.length +
      ventes.length +
      lignesDeVente.length +
      clotures.length +
      clients.length +
      dettes.length +
      paiementsDette.length +
      planningsInventaire.length +
      sessionsInventaire.length +
      lignesInventaire.length;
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

  static const Set<String> _collectionsImmuables = {
    "paiements_dette",
    "mouvements",
    "lignes_de_vente",
    "historique_prix",
  };

  @override
  Future<void> ecrireDansCollection({
    required String boutiqueId,
    required String collection,
    required List<Map<String, Object?>> documents,
  }) async {
    if (documents.isEmpty) {
      return;
    }
    final refCollection = _firestore
        .collection("boutiques")
        .doc(boutiqueId)
        .collection(collection);
    final immuable = _collectionsImmuables.contains(collection);
    // Firestore limite les lots a 500 operations : on decoupe par paquets de 400
    const taillePaquet = 400;
    for (var debut = 0; debut < documents.length; debut += taillePaquet) {
      var fin = debut + taillePaquet;
      if (fin > documents.length) {
        fin = documents.length;
      }
      final lot = _firestore.batch();
      var aDesEcritures = false;
      for (final document in documents.sublist(debut, fin)) {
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
        aDesEcritures = true;
      }
      if (aDesEcritures) {
        await lot.commit();
      }
    }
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

// sauvegarde et restauration completes dans boutiques/{id}/<collection>, en respectant les roles
class ServiceSauvegardeEtRestaurationFirestore {
  ServiceSauvegardeEtRestaurationFirestore(this._stockage);

  final StockageSauvegardeFirestore _stockage;

  Future<void> sauvegarder({
    required String boutiqueId,
    required Role role,
    required SauvegardeBoutique donnees,
    String? utilisateurId,
  }) async {
    if (role == Role.gerant) {
      await _stockage.ecrireDansCollection(
        boutiqueId: boutiqueId,
        collection: "boutique_info",
        documents: donnees.boutiques,
      );
      await _stockage.ecrireDansCollection(
        boutiqueId: boutiqueId,
        collection: "emplacements",
        documents: donnees.emplacements,
      );
      await _stockage.ecrireDansCollection(
        boutiqueId: boutiqueId,
        collection: "reglages",
        documents: donnees.reglages,
      );
      await _stockage.ecrireDansCollection(
        boutiqueId: boutiqueId,
        collection: "utilisateurs",
        documents: donnees.utilisateurs,
      );
      await _stockage.ecrireDansCollection(
        boutiqueId: boutiqueId,
        collection: "plannings_inventaire",
        documents: donnees.planningsInventaire,
      );
    }

    // les regles Firestore reservent le catalogue, les lots, les couts et conditionnements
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
        collection: "reglages_vente",
        documents: donnees.reglagesVente,
      );
      await _stockage.ecrireDansCollection(
        boutiqueId: boutiqueId,
        collection: "conditionnements",
        documents: donnees.conditionnements,
      );
      await _stockage.ecrireDansCollection(
        boutiqueId: boutiqueId,
        collection: "historique_prix",
        documents: donnees.historiquePrix,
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

    // le vendeur n'envoie que ses mouvements de vente negatifs (aligne sur firestore.rules)
    var mouvements = donnees.mouvements;
    if (role == Role.vendeur) {
      mouvements = _filtrerMouvementsVendeur(donnees.mouvements, utilisateurId);
    }
    await _stockage.ecrireDansCollection(
      boutiqueId: boutiqueId,
      collection: "mouvements",
      documents: mouvements,
    );

    if (role == Role.gerant) {
      await _stockage.ecrireDansCollection(
        boutiqueId: boutiqueId,
        collection: "lignes_de_vente",
        documents: donnees.lignesDeVente,
      );
      await _stockage.ecrireDansCollection(
        boutiqueId: boutiqueId,
        collection: "clotures",
        documents: donnees.clotures,
      );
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
    if (role == Role.gerant || role == Role.magasinier) {
      await _stockage.ecrireDansCollection(
        boutiqueId: boutiqueId,
        collection: "sessions_inventaire",
        documents: donnees.sessionsInventaire,
      );
      await _stockage.ecrireDansCollection(
        boutiqueId: boutiqueId,
        collection: "lignes_inventaire",
        documents: donnees.lignesInventaire,
      );
    }
    if (role == Role.gerant || role == Role.vendeur) {
      await _stockage.ecrireDansCollection(
        boutiqueId: boutiqueId,
        collection: "clients",
        documents: donnees.clients,
      );
    }
    var paiements = donnees.paiementsDette;
    if (role == Role.vendeur) {
      paiements = _filtrerParAuteur(donnees.paiementsDette, utilisateurId);
    }
    if (role == Role.gerant || role == Role.vendeur) {
      await _stockage.ecrireDansCollection(
        boutiqueId: boutiqueId,
        collection: "paiements_dette",
        documents: paiements,
      );
    }
  }

  List<Map<String, Object?>> _filtrerMouvementsVendeur(
    List<Map<String, Object?>> mouvements,
    String? utilisateurId,
  ) {
    final resultat = <Map<String, Object?>>[];
    for (final m in mouvements) {
      if (m["typeDeMouvement"] != "vente") {
        continue;
      }
      final variation = m["variation"];
      if (variation is! int || variation >= 0) {
        continue;
      }
      if (utilisateurId != null && m["utilisateurId"] != utilisateurId) {
        continue;
      }
      resultat.add(m);
    }
    return resultat;
  }

  List<Map<String, Object?>> _filtrerParAuteur(
    List<Map<String, Object?>> documents,
    String? utilisateurId,
  ) {
    if (utilisateurId == null) {
      return documents;
    }
    return [
      for (final d in documents)
        if (!d.containsKey("utilisateurId") || d["utilisateurId"] == utilisateurId) d,
    ];
  }

  Future<SauvegardeBoutique> restaurer({
    required String boutiqueId,
    required Role role,
  }) async {
    Future<List<Map<String, Object?>>> lire(String collection) {
      return _stockage.lireCollection(boutiqueId: boutiqueId, collection: collection);
    }

    var coutsLots = const <Map<String, Object?>>[];
    if (role != Role.vendeur) {
      coutsLots = await lire("couts_lots");
    }

    return SauvegardeBoutique(
      boutiques: await lire("boutique_info"),
      emplacements: await lire("emplacements"),
      reglages: await lire("reglages"),
      utilisateurs: await lire("utilisateurs"),
      produits: await lire("produits"),
      declinaisons: await lire("declinaisons"),
      reglagesVente: await lire("reglages_vente"),
      conditionnements: await lire("conditionnements"),
      historiquePrix: await lire("historique_prix"),
      lots: await lire("lots"),
      coutsLots: coutsLots,
      mouvements: await lire("mouvements"),
      ventes: await lire("ventes"),
      lignesDeVente: await lire("lignes_de_vente"),
      clotures: await lire("clotures"),
      clients: await lire("clients"),
      dettes: await lire("dettes"),
      paiementsDette: await lire("paiements_dette"),
      planningsInventaire: await lire("plannings_inventaire"),
      sessionsInventaire: await lire("sessions_inventaire"),
      lignesInventaire: await lire("lignes_inventaire"),
    );
  }
}
