import "package:go_mystock/fonctionnalites/credit/domaine/entites/client_credit.dart";

abstract interface class DepotDeCredit {
  Future<void> enregistrerClient(ClientCredit client);

  Future<ClientCredit?> trouverClient(String clientId);

  Future<List<ClientCredit>> listerClients(String boutiqueId);

  Future<void> enregistrerDette(Dette dette);

  Future<Dette?> trouverDette(String detteId);

  Future<List<Dette>> listerDettesDuClient(String clientId);

  Future<List<Dette>> listerToutesLesDettes(String boutiqueId);

  Future<void> enregistrerPaiement(PaiementDette paiement);

  Future<List<PaiementDette>> listerPaiements(String detteId);

  // annulation logique : la dette n'est jamais supprimee
  Future<void> annulerDette({
    required String detteId,
    required String motif,
    required String annuleePar,
  });
}
