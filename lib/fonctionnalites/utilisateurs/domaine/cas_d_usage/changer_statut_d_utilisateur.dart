import "package:go_mystock/fonctionnalites/authentification/domaine/depots/depot_d_authentification.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/erreurs_d_authentification.dart";
import "package:go_mystock/fonctionnalites/utilisateurs/domaine/entites/erreurs_d_utilisateurs.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/erreurs_de_vente.dart";
import "package:go_mystock/noyau/securite/politique_de_permissions.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/types/resultat.dart";

// desactiver coupe l'acces sans effacer : les ventes et mouvements gardent leur auteur
class ChangerStatutDUtilisateur {
  ChangerStatutDUtilisateur({required DepotDUtilisateurs depotDUtilisateurs})
    : _depotDUtilisateurs = depotDUtilisateurs;

  final DepotDUtilisateurs _depotDUtilisateurs;

  Future<Resultat<void>> executer({
    required String boutiqueId,
    required String approbateurId,
    required Role roleDeLApprobateur,
    required String utilisateurId,
    required bool estActif,
  }) async {
    if (!PolitiqueDePermissions.autorise(roleDeLApprobateur, Permission.gererUtilisateurs)) {
      return const Echec<void>(PermissionRefusee("seul un gerant gere les comptes"));
    }
    final cible = await _depotDUtilisateurs.trouver(utilisateurId);
    if (cible == null || cible.boutiqueId != boutiqueId) {
      return const Echec<void>(UtilisateurIntrouvable());
    }
    if (!estActif && cible.role == Role.gerant) {
      return const Echec<void>(ActionInterdite("un gerant ne peut pas etre desactive"));
    }
    if (cible.estActif == estActif) {
      return const Succes<void>(null);
    }
    await _depotDUtilisateurs.changerLeStatut(utilisateurId: utilisateurId, estActif: estActif);
    return const Succes<void>(null);
  }
}
