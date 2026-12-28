import "package:cloud_firestore/cloud_firestore.dart";
import "package:firebase_auth/firebase_auth.dart";

import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/source_de_catalogue.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/erreurs_de_telechargement.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/lot_de_catalogue.dart";
import "package:go_mystock/noyau/types/resultat.dart";

// lit directement les collections produits et declinaisons de la boutique dans Firestore
class SourceDeCatalogueFirestore implements SourceDeCatalogue {
  SourceDeCatalogueFirestore({
    required FirebaseFirestore firestore,
    required FirebaseAuth auth,
  }) : _firestore = firestore,
       _auth = auth;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  static const Set<String> _CODES_TEMPORAIRES = {
    "unavailable",
    "deadline-exceeded",
    "internal",
    "resource-exhausted",
    "aborted",
    "cancelled",
    "unknown",
  };

  @override
  Future<Resultat<LotDeCatalogue>> lireDepuis({
    required String? curseur,
    required int limite,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      return const Echec<LotDeCatalogue>(ConnexionExpiree());
    }
    try {
      final compte = await _firestore.collection("comptes").doc(uid).get();
      final boutiqueId = compte.data()?["boutiqueId"] as String?;
      if (boutiqueId == null || boutiqueId.isEmpty) {
        return const Echec<LotDeCatalogue>(
          TelechargementRefuse("aucune boutique associee au compte"),
        );
      }

      final racine = _firestore.collection("boutiques").doc(boutiqueId);
      Query<Map<String, dynamic>> requeteProduits =
          racine.collection("produits").orderBy("modifieLe").limit(limite);
      Query<Map<String, dynamic>> requeteDeclinaisons =
          racine.collection("declinaisons").orderBy("modifieLe").limit(limite);

      if (curseur != null) {
        requeteProduits = requeteProduits.startAfter([curseur]);
        requeteDeclinaisons = requeteDeclinaisons.startAfter([curseur]);
      }

      final captureProduits = await requeteProduits.get();
      final captureDeclinaisons = await requeteDeclinaisons.get();

      final produits = captureProduits.docs.map((doc) => doc.data()).toList();
      final declinaisons = captureDeclinaisons.docs.map((doc) => doc.data()).toList();
      final estComplet = produits.length < limite && declinaisons.length < limite;
      final nouveauCurseur = _curseurLePlusRecent(produits, declinaisons, curseur);

      return Succes<LotDeCatalogue>(
        lireLaReponse({
          "produits": produits,
          "declinaisons": declinaisons,
          "curseur": nouveauCurseur,
          "estComplet": estComplet,
        }),
      );
    } on FirebaseException catch (erreur) {
      if (erreur.code == "unauthenticated") {
        return const Echec<LotDeCatalogue>(ConnexionExpiree());
      }
      if (_CODES_TEMPORAIRES.contains(erreur.code)) {
        return Echec<LotDeCatalogue>(ServeurInjoignable(erreur.message ?? erreur.code));
      }
      return Echec<LotDeCatalogue>(TelechargementRefuse(erreur.message ?? erreur.code));
    } on Object {
      return const Echec<LotDeCatalogue>(ReponseDeCatalogueInvalide());
    }
  }

  static String? _curseurLePlusRecent(
    List<Map<String, dynamic>> produits,
    List<Map<String, dynamic>> declinaisons,
    String? curseurActuel,
  ) {
    var plusRecent = curseurActuel;
    for (final document in [...produits, ...declinaisons]) {
      final date = document["modifieLe"];
      if (date is String) {
        if (plusRecent == null || date.compareTo(plusRecent) > 0) {
          plusRecent = date;
        }
      }
    }
    return plusRecent;
  }

  // public pour les tests : transforme une charge structuree en lot, ou echoue
  static LotDeCatalogue lireLaReponse(Map<Object?, Object?> donnees) {
    final produits = (donnees["produits"]! as List<Object?>)
        .map((brut) => ProduitRecu.depuisJson(brut! as Map<Object?, Object?>))
        .toList();
    final declinaisons = (donnees["declinaisons"]! as List<Object?>)
        .map((brut) => DeclinaisonRecue.depuisJson(brut! as Map<Object?, Object?>))
        .toList();
    return LotDeCatalogue(
      produits: produits,
      declinaisons: declinaisons,
      curseur: donnees["curseur"] as String?,
      estComplet: donnees["estComplet"]! as bool,
    );
  }
}
