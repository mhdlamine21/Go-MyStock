import "package:go_mystock/fonctionnalites/authentification/domaine/depots/depot_d_authentification.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/credentiel.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/erreurs_d_authentification.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/pin.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/services/hacheur_de_pin.dart";
import "package:go_mystock/fonctionnalites/utilisateurs/domaine/entites/erreurs_d_utilisateurs.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/erreurs_de_vente.dart";
import "package:go_mystock/noyau/constantes.dart";
import "package:go_mystock/noyau/securite/politique_de_permissions.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/types/resultat.dart";

// code oublie : le gerant en fixe un nouveau, ce qui leve aussi un verrouillage
// pour son propre code, la personne passe par « changer mon code » avec l'ancien
class ReinitialiserPin {
  ReinitialiserPin({
    required DepotDUtilisateurs depotDUtilisateurs,
    required DepotDeCredentiels depotDeCredentiels,
    required HacheurDePin hacheur,
  }) : _depotDUtilisateurs = depotDUtilisateurs,
       _depotDeCredentiels = depotDeCredentiels,
       _hacheur = hacheur;

  final DepotDUtilisateurs _depotDUtilisateurs;
  final DepotDeCredentiels _depotDeCredentiels;
  final HacheurDePin _hacheur;

  Future<Resultat<void>> executer({
    required String boutiqueId,
    required String approbateurId,
    required Role roleDeLApprobateur,
    required String utilisateurId,
    required String nouveauPin,
  }) async {
    if (!PolitiqueDePermissions.autorise(roleDeLApprobateur, Permission.gererUtilisateurs)) {
      return const Echec<void>(PermissionRefusee("seul un gerant gere les comptes"));
    }
    if (utilisateurId == approbateurId) {
      return const Echec<void>(ActionInterdite("pour votre code, utilisez changer mon code"));
    }
    final pin = Pin.creer(nouveauPin);
    final erreurPin = pin.erreurOuNull;
    if (erreurPin != null) {
      return Echec<void>(erreurPin);
    }
    final cible = await _depotDUtilisateurs.trouver(utilisateurId);
    if (cible == null || cible.boutiqueId != boutiqueId) {
      return const Echec<void>(UtilisateurIntrouvable());
    }

    final sel = _hacheur.genererSel();
    await _depotDeCredentiels.enregistrer(
      Credentiel(
        utilisateurId: utilisateurId,
        sel: sel,
        empreinte: _hacheur.hacher(
          chiffres: pin.valeurOuNull!.chiffres,
          sel: sel,
          iterations: ITERATIONS_PBKDF2_PAR_DEFAUT,
        ),
        iterations: ITERATIONS_PBKDF2_PAR_DEFAUT,
        echecsConsecutifs: 0,
      ),
    );
    return const Succes<void>(null);
  }
}
