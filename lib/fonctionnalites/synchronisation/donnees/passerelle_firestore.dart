import "dart:convert";

import "package:cloud_firestore/cloud_firestore.dart";
import "package:firebase_auth/firebase_auth.dart";

import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/passerelle_serveur.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/operation_en_attente.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/reponse_du_serveur.dart";

// contrat minimal pour envoyer les operations dans Firestore et pouvoir tester sans reseau
abstract interface class StockageOperationsFirestore {
  String? get utilisateurUid;
  Future<String?> boutiqueCourante(String uid);
  Future<bool> operationExiste({required String boutiqueId, required String operationId});
  Future<void> creerOperation({
    required String boutiqueId,
    required OperationEnAttente operation,
    required Object? charge,
    required String auteurUid,
  });
}

class _StockageOperationsCloudFirestore implements StockageOperationsFirestore {
  _StockageOperationsCloudFirestore({
    required FirebaseFirestore firestore,
    required FirebaseAuth auth,
  }) : _firestore = firestore,
       _auth = auth;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  @override
  String? get utilisateurUid => _auth.currentUser?.uid;

  @override
  Future<String?> boutiqueCourante(String uid) async {
    final document = await _firestore.collection("comptes").doc(uid).get();
    final donnees = document.data();
    if (donnees == null) {
      return null;
    }
    return donnees["boutiqueId"] as String?;
  }

  @override
  Future<bool> operationExiste({required String boutiqueId, required String operationId}) async {
    final document = await _firestore
        .collection("boutiques")
        .doc(boutiqueId)
        .collection("operations")
        .doc(operationId)
        .get();
    return document.exists;
  }

  @override
  Future<void> creerOperation({
    required String boutiqueId,
    required OperationEnAttente operation,
    required Object? charge,
    required String auteurUid,
  }) async {
    final reference = _firestore
        .collection("boutiques")
        .doc(boutiqueId)
        .collection("operations")
        .doc(operation.id);
    await reference.set({
      "operationId": operation.id,
      "type": operation.typeDOperation.name,
      "charge": charge,
      "auteurUid": auteurUid,
      "creeLe": operation.creeLe.toUtc().toIso8601String(),
    });
  }
}

// envoie directement une operation dans Firestore sous boutiques/{boutiqueId}/operations/{operationId}
// sans Cloud Functions : l'identifiant d'operation garantit l'absence de doublon (idempotence)
class PasserelleFirestore implements PasserelleServeur {
  PasserelleFirestore(this._stockage);

  factory PasserelleFirestore.firebase({
    required FirebaseFirestore firestore,
    required FirebaseAuth auth,
  }) {
    return PasserelleFirestore(
      _StockageOperationsCloudFirestore(firestore: firestore, auth: auth),
    );
  }

  final StockageOperationsFirestore _stockage;

  static const Set<String> _CODES_TEMPORAIRES = {
    "unavailable",
    "deadline-exceeded",
    "internal",
    "resource-exhausted",
    "aborted",
    "cancelled",
    "unknown",
  };

  static const Set<String> _CODES_SESSION = {"unauthenticated"};

  @override
  Future<ReponseDuServeur> envoyer(OperationEnAttente operation) async {
    final uid = _stockage.utilisateurUid;
    if (uid == null) {
      return const SessionExpiree();
    }

    Object? charge;
    try {
      charge = jsonDecode(operation.chargeJson);
    } on FormatException catch (erreur) {
      return OperationRefusee(
        code: "invalid-argument",
        message: "charge json invalide : ${erreur.message}",
      );
    }

    try {
      final boutiqueId = await _stockage.boutiqueCourante(uid);
      if (boutiqueId == null || boutiqueId.isEmpty) {
        return const OperationRefusee(
          code: "permission-denied",
          message: "aucune boutique associee au compte",
        );
      }

      final existeDeja = await _stockage.operationExiste(
        boutiqueId: boutiqueId,
        operationId: operation.id,
      );
      if (existeDeja) {
        return const OperationAcceptee(estDejaRecue: true);
      }

      await _stockage.creerOperation(
        boutiqueId: boutiqueId,
        operation: operation,
        charge: charge,
        auteurUid: uid,
      );
      return const OperationAcceptee();
    } on FirebaseException catch (erreur) {
      return _interpreter(erreur);
    }
  }

  ReponseDuServeur _interpreter(FirebaseException erreur) {
    if (_CODES_SESSION.contains(erreur.code)) {
      return const SessionExpiree();
    }
    if (erreur.code == "already-exists") {
      return const OperationAcceptee(estDejaRecue: true);
    }
    if (_CODES_TEMPORAIRES.contains(erreur.code)) {
      return ServeurIndisponible(erreur.message ?? erreur.code);
    }
    return OperationRefusee(code: erreur.code, message: erreur.message ?? "operation refusee");
  }
}
