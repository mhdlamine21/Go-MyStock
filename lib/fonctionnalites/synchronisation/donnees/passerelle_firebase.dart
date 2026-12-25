import "dart:convert";

import "package:cloud_functions/cloud_functions.dart";

import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/passerelle_serveur.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/operation_en_attente.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/reponse_du_serveur.dart";

// envoie une operation a la cloud function envoyerOperation, qui valide role, droits et totaux
// la fonction est idempotente : renvoyer la meme operation repond "deja_recue"
class PasserelleFirebase implements PasserelleServeur {
  PasserelleFirebase(this._fonctions);

  final FirebaseFunctions _fonctions;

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
    final appel = _fonctions.httpsCallable("envoyerOperation");
    try {
      final reponse = await appel.call<Map<Object?, Object?>>({
        "operationId": operation.id,
        "type": operation.typeDOperation.name,
        "charge": jsonDecode(operation.chargeJson),
      });
      final statut = reponse.data["statut"];
      if (statut == "acceptee") {
        return const OperationAcceptee();
      }
      if (statut == "deja_recue") {
        return const OperationAcceptee(estDejaRecue: true);
      }
      return const ServeurIndisponible("reponse du serveur inattendue");
    } on FirebaseFunctionsException catch (erreur) {
      return _interpreter(erreur);
    }
  }

  ReponseDuServeur _interpreter(FirebaseFunctionsException erreur) {
    if (_CODES_SESSION.contains(erreur.code)) {
      return const SessionExpiree();
    }
    if (_CODES_TEMPORAIRES.contains(erreur.code)) {
      return ServeurIndisponible(erreur.message ?? erreur.code);
    }
    // permission-denied, invalid-argument, failed-precondition : le serveur dit non pour de bon
    return OperationRefusee(code: erreur.code, message: erreur.message ?? "operation refusee");
  }
}
