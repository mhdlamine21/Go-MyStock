import "package:cloud_firestore/cloud_firestore.dart";
import "package:firebase_auth/firebase_auth.dart";

import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/source_de_journal.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/erreurs_de_telechargement.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/page_de_journal.dart";
import "package:go_mystock/noyau/types/resultat.dart";

// lit directement une collection du journal de la boutique dans Firestore
class SourceDeJournalFirestore implements SourceDeJournal {
  SourceDeJournalFirestore({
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
  Future<Resultat<PageDeJournal>> lire({
    required RessourceDuJournal ressource,
    required String? curseur,
    required int limite,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      return const Echec<PageDeJournal>(ConnexionExpiree());
    }
    try {
      final compte = await _firestore.collection("comptes").doc(uid).get();
      final boutiqueId = compte.data()?["boutiqueId"] as String?;
      if (boutiqueId == null || boutiqueId.isEmpty) {
        return const Echec<PageDeJournal>(
          TelechargementRefuse("aucune boutique associee au compte"),
        );
      }

      Query<Map<String, dynamic>> requete = _firestore
          .collection("boutiques")
          .doc(boutiqueId)
          .collection(ressource.nomServeur)
          .orderBy(FieldPath.documentId)
          .limit(limite);

      if (curseur != null) {
        requete = requete.startAfter([curseur]);
      }

      final capture = await requete.get();
      final documents = capture.docs.map((doc) => doc.data()).toList();
      final estComplet = capture.docs.length < limite;
      String? nouveauCurseur = curseur;
      if (capture.docs.isNotEmpty) {
        nouveauCurseur = capture.docs.last.id;
      }

      return Succes<PageDeJournal>(
        lireLaReponse({
          "documents": documents,
          "curseur": nouveauCurseur,
          "estComplet": estComplet,
        }),
      );
    } on FirebaseException catch (erreur) {
      if (erreur.code == "unauthenticated") {
        return const Echec<PageDeJournal>(ConnexionExpiree());
      }
      if (_CODES_TEMPORAIRES.contains(erreur.code)) {
        return Echec<PageDeJournal>(ServeurInjoignable(erreur.message ?? erreur.code));
      }
      return Echec<PageDeJournal>(TelechargementRefuse(erreur.message ?? erreur.code));
    } on Object {
      return const Echec<PageDeJournal>(ReponseDeCatalogueInvalide());
    }
  }

  // public pour les tests : transforme une charge structuree en page, ou echoue
  static PageDeJournal lireLaReponse(Map<Object?, Object?> donnees) {
    final documents = (donnees["documents"]! as List<Object?>)
        .map((brut) => brut! as Map<Object?, Object?>)
        .toList();
    return PageDeJournal(
      documents: documents,
      curseur: donnees["curseur"] as String?,
      estComplet: donnees["estComplet"]! as bool,
    );
  }
}
