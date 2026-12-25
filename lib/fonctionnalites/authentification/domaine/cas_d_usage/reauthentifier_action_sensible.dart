import "package:go_mystock/fonctionnalites/authentification/domaine/cas_d_usage/verifier_pin.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/depots/depot_d_authentification.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/action_sensible.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/erreurs_d_authentification.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/utilisateur.dart";
import "package:go_mystock/noyau/securite/politique_de_permissions.dart";
import "package:go_mystock/noyau/types/resultat.dart";

// une action sensible demande le code d'un utilisateur qui a le droit de l'approuver
// le resultat porte l'approbateur : il est inscrit au journal d'audit
class ReauthentifierActionSensible {
  ReauthentifierActionSensible({
    required DepotDUtilisateurs depotDUtilisateurs,
    required VerifierPin verifierPin,
  }) : _depotDUtilisateurs = depotDUtilisateurs,
       _verifierPin = verifierPin;

  final DepotDUtilisateurs _depotDUtilisateurs;
  final VerifierPin _verifierPin;

  Future<Resultat<Utilisateur>> executer({
    required String approbateurId,
    required String pin,
    required ActionSensible action,
  }) async {
    final approbateur = await _depotDUtilisateurs.trouver(approbateurId);
    if (approbateur == null) {
      return const Echec<Utilisateur>(UtilisateurIntrouvable());
    }
    final aLeDroit = PolitiqueDePermissions.autorise(approbateur.role, action.permissionRequise);
    if (!aLeDroit) {
      return const Echec<Utilisateur>(
        ApprobationRefusee("seul un gerant peut approuver cette action"),
      );
    }
    return _verifierPin.executer(utilisateurId: approbateurId, pin: pin);
  }
}
