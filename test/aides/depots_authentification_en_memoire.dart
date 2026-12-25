import "package:go_mystock/fonctionnalites/authentification/domaine/depots/depot_d_authentification.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/credentiel.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/utilisateur.dart";

class DepotDUtilisateursEnMemoire implements DepotDUtilisateurs {
  final Map<String, Utilisateur> utilisateurs = {};

  @override
  Future<Utilisateur?> trouver(String utilisateurId) async => utilisateurs[utilisateurId];

  @override
  Future<List<Utilisateur>> listerActifs(String boutiqueId) async {
    return utilisateurs.values
        .where((utilisateur) => utilisateur.boutiqueId == boutiqueId && utilisateur.estActif)
        .toList();
  }

  @override
  Future<List<Utilisateur>> listerTous(String boutiqueId) async {
    return utilisateurs.values
        .where((utilisateur) => utilisateur.boutiqueId == boutiqueId)
        .toList();
  }

  final Map<String, Credentiel> credentielsCrees = {};

  @override
  Future<Set<String>> identifiantsSansCode(String boutiqueId) async {
    return {
      for (final utilisateur in utilisateurs.values)
        if (utilisateur.boutiqueId == boutiqueId && !credentielsCrees.containsKey(utilisateur.id))
          utilisateur.id,
    };
  }

  @override
  Future<void> creer({
    required Utilisateur utilisateur,
    required Credentiel credentiel,
    required DateTime creeLe,
  }) async {
    utilisateurs[utilisateur.id] = utilisateur;
    credentielsCrees[utilisateur.id] = credentiel;
  }

  @override
  Future<void> changerLeStatut({required String utilisateurId, required bool estActif}) async {
    final existant = utilisateurs[utilisateurId]!;
    utilisateurs[utilisateurId] = Utilisateur(
      id: existant.id,
      boutiqueId: existant.boutiqueId,
      nom: existant.nom,
      role: existant.role,
      estActif: estActif,
    );
  }
}

class DepotDeCredentielsEnMemoire implements DepotDeCredentiels {
  final Map<String, Credentiel> credentiels = {};

  @override
  Future<Credentiel?> trouver(String utilisateurId) async => credentiels[utilisateurId];

  @override
  Future<void> enregistrer(Credentiel credentiel) async {
    credentiels[credentiel.utilisateurId] = credentiel;
  }
}
