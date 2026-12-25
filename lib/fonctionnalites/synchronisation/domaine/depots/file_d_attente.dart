import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/operation_en_attente.dart";

// file des operations a envoyer au serveur, persistante et reprenable
abstract interface class FileDAttente {
  // operations pretes a partir, les plus anciennes d'abord
  Future<List<OperationEnAttente>> prochainesOperations({
    required DateTime maintenant,
    required int limite,
  });

  Future<void> marquerEnvoyee(String operationId);

  // compte l'echec, programme le prochain essai, ou bloque l'operation apres trop d'echecs
  Future<void> enregistrerEchec({
    required String operationId,
    required String message,
    required DateTime maintenant,
  });

  // bloque tout de suite une operation que le serveur a refusee : reessayer ne servirait a rien
  Future<void> bloquer({required String operationId, required String message});

  Future<List<OperationEnAttente>> operationsBloquees();

  // remet une operation bloquee dans la file avec un compteur neuf
  Future<void> reessayer(String operationId);

  // abandonne une operation bloquee, elle reste visible dans l'historique
  // le motif, s'il existe, est ajoute a la derniere erreur pour garder la trace
  Future<void> abandonner(String operationId, {String? motif});

  Future<OperationEnAttente?> trouver(String operationId);

  // tout sauf les operations envoyees : en attente, bloquees et abandonnees, recentes d'abord
  Future<List<OperationEnAttente>> operationsASuivre({required int limite});

  Future<int> nombreEnAttente();
}
