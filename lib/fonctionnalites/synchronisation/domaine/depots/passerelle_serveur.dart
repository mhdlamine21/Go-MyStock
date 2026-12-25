import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/operation_en_attente.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/reponse_du_serveur.dart";

// seul point de contact avec le reseau : le moteur ne connait ni firebase ni http
abstract interface class PasserelleServeur {
  Future<ReponseDuServeur> envoyer(OperationEnAttente operation);
}

abstract interface class EtatDuReseau {
  Future<bool> estEnLigne();
}
