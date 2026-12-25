import "package:go_mystock/fonctionnalites/authentification/domaine/entites/credentiel.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/utilisateur.dart";

abstract interface class DepotDUtilisateurs {
  Future<Utilisateur?> trouver(String utilisateurId);

  Future<List<Utilisateur>> listerActifs(String boutiqueId);

  // actifs et desactives : un compte desactive reste dans l'historique des ventes
  Future<List<Utilisateur>> listerTous(String boutiqueId);

  // comptes recus d'un autre telephone : le code secret n'est jamais envoye, il reste a definir ici
  Future<Set<String>> identifiantsSansCode(String boutiqueId);

  // ecrit l'utilisateur et son credentiel ensemble ou rien
  Future<void> creer({
    required Utilisateur utilisateur,
    required Credentiel credentiel,
    required DateTime creeLe,
  });

  Future<void> changerLeStatut({required String utilisateurId, required bool estActif});
}

abstract interface class DepotDeCredentiels {
  Future<Credentiel?> trouver(String utilisateurId);

  // remplace le credentiel complet : nouveau pin, compteur d'echecs ou verrouillage
  Future<void> enregistrer(Credentiel credentiel);
}
