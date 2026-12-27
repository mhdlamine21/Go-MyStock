import "package:cloud_firestore/cloud_firestore.dart";
import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/operation_en_attente.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/reponse_du_serveur.dart";
import "package:go_mystock/fonctionnalites/synchronisation/donnees/passerelle_firestore.dart";

class _FauxStockageOperations implements StockageOperationsFirestore {
  _FauxStockageOperations({
    this.utilisateurUid = "uid-gerant",
    this.boutiqueId = "boutique-1",
  });

  @override
  String? utilisateurUid;

  String? boutiqueId;
  final Set<String> operationsEnregistrees = {};
  FirebaseException? erreurALever;
  Map<String, Object?>? dernierEnregistrement;

  @override
  Future<String?> boutiqueCourante(String uid) async {
    final erreur = erreurALever;
    if (erreur != null) {
      throw erreur;
    }
    return boutiqueId;
  }

  @override
  Future<bool> operationExiste({required String boutiqueId, required String operationId}) async {
    final erreur = erreurALever;
    if (erreur != null) {
      throw erreur;
    }
    return operationsEnregistrees.contains("$boutiqueId/$operationId");
  }

  @override
  Future<void> creerOperation({
    required String boutiqueId,
    required OperationEnAttente operation,
    required Object? charge,
    required String auteurUid,
  }) async {
    final erreur = erreurALever;
    if (erreur != null) {
      throw erreur;
    }
    operationsEnregistrees.add("$boutiqueId/${operation.id}");
    dernierEnregistrement = {
      "boutiqueId": boutiqueId,
      "operationId": operation.id,
      "type": operation.typeDOperation.name,
      "charge": charge,
      "auteurUid": auteurUid,
    };
  }
}

OperationEnAttente _operation({
  String id = "op-1",
  String chargeJson = "{\"total\": 1500}",
}) {
  return OperationEnAttente(
    id: id,
    typeDOperation: TypeDOperation.vente,
    chargeJson: chargeJson,
    statut: StatutOperation.enAttente,
    tentatives: 0,
    creeLe: DateTime.utc(2026, 12, 26, 10, 0),
  );
}

void main() {
  test("operation acceptee et enregistree une seule fois", () async {
    final stockage = _FauxStockageOperations();
    final passerelle = PasserelleFirestore(stockage);

    final reponse = await passerelle.envoyer(_operation());

    expect(reponse, isA<OperationAcceptee>());
    expect((reponse as OperationAcceptee).estDejaRecue, isFalse);
    expect(stockage.operationsEnregistrees, contains("boutique-1/op-1"));
    expect(stockage.dernierEnregistrement?["auteurUid"], "uid-gerant");
  });

  test("operation deja recue detectee sans doublon", () async {
    final stockage = _FauxStockageOperations();
    stockage.operationsEnregistrees.add("boutique-1/op-1");
    final passerelle = PasserelleFirestore(stockage);

    final reponse = await passerelle.envoyer(_operation());

    expect(reponse, isA<OperationAcceptee>());
    expect((reponse as OperationAcceptee).estDejaRecue, isTrue);
    expect(stockage.dernierEnregistrement, isNull);
  });

  test("already-exists retourne par Firestore est traite comme deja recu", () async {
    final stockage = _FauxStockageOperations()
      ..erreurALever = FirebaseException(
        plugin: "cloud_firestore",
        code: "already-exists",
        message: "document deja present",
      );
    final passerelle = PasserelleFirestore(stockage);

    final reponse = await passerelle.envoyer(_operation());

    expect(reponse, isA<OperationAcceptee>());
    expect((reponse as OperationAcceptee).estDejaRecue, isTrue);
  });

  test("operation refusee quand les regles Firestore refusent", () async {
    final stockage = _FauxStockageOperations()
      ..erreurALever = FirebaseException(
        plugin: "cloud_firestore",
        code: "permission-denied",
        message: "acces interdit",
      );
    final passerelle = PasserelleFirestore(stockage);

    final reponse = await passerelle.envoyer(_operation());

    expect(reponse, isA<OperationRefusee>());
    final refus = reponse as OperationRefusee;
    expect(refus.code, "permission-denied");
    expect(refus.message, "acces interdit");
  });

  test("operation refusee si le compte n'a aucune boutique", () async {
    final stockage = _FauxStockageOperations(boutiqueId: null);
    final passerelle = PasserelleFirestore(stockage);

    final reponse = await passerelle.envoyer(_operation());

    expect(reponse, isA<OperationRefusee>());
    expect((reponse as OperationRefusee).code, "permission-denied");
  });

  test("operation refusee si le json de charge est invalide", () async {
    final stockage = _FauxStockageOperations();
    final passerelle = PasserelleFirestore(stockage);

    final reponse = await passerelle.envoyer(_operation(chargeJson: "{pas du json"));

    expect(reponse, isA<OperationRefusee>());
    expect((reponse as OperationRefusee).code, "invalid-argument");
  });

  test("reseau coupe ou serveur indisponible retourne ServeurIndisponible", () async {
    final stockage = _FauxStockageOperations()
      ..erreurALever = FirebaseException(
        plugin: "cloud_firestore",
        code: "unavailable",
        message: "reseau hors ligne",
      );
    final passerelle = PasserelleFirestore(stockage);

    final reponse = await passerelle.envoyer(_operation());

    expect(reponse, isA<ServeurIndisponible>());
    expect((reponse as ServeurIndisponible).message, "reseau hors ligne");
  });

  test("sans utilisateur connecte retourne SessionExpiree", () async {
    final stockage = _FauxStockageOperations(utilisateurUid: null);
    final passerelle = PasserelleFirestore(stockage);

    final reponse = await passerelle.envoyer(_operation());

    expect(reponse, isA<SessionExpiree>());
  });

  test("erreur unauthenticated retourne SessionExpiree", () async {
    final stockage = _FauxStockageOperations()
      ..erreurALever = FirebaseException(
        plugin: "cloud_firestore",
        code: "unauthenticated",
        message: "jeton expire",
      );
    final passerelle = PasserelleFirestore(stockage);

    final reponse = await passerelle.envoyer(_operation());

    expect(reponse, isA<SessionExpiree>());
  });
}
