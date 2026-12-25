import "package:go_mystock/fonctionnalites/authentification/domaine/depots/depot_d_authentification.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/credentiel.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/pin.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/utilisateur.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/services/hacheur_de_pin.dart";
import "package:go_mystock/fonctionnalites/utilisateurs/domaine/entites/erreurs_d_utilisateurs.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/erreurs_de_vente.dart";
import "package:go_mystock/noyau/constantes.dart";
import "package:go_mystock/noyau/identifiants/generateur_d_identifiants.dart";
import "package:go_mystock/noyau/securite/politique_de_permissions.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/resultat.dart";

// le gerant cree les comptes de son equipe : vendeur ou magasinier, jamais un autre gerant
class CreerUtilisateur {
  CreerUtilisateur({
    required DepotDUtilisateurs depotDUtilisateurs,
    required HacheurDePin hacheur,
    required GenerateurDIdentifiants generateur,
    required Horloge horloge,
  }) : _depotDUtilisateurs = depotDUtilisateurs,
       _hacheur = hacheur,
       _generateur = generateur,
       _horloge = horloge;

  static const int LONGUEUR_NOM_MAXIMUM = 120;
  static const Set<Role> ROLES_CREABLES = {Role.vendeur, Role.magasinier};

  final DepotDUtilisateurs _depotDUtilisateurs;
  final HacheurDePin _hacheur;
  final GenerateurDIdentifiants _generateur;
  final Horloge _horloge;

  Future<Resultat<Utilisateur>> executer({
    required String boutiqueId,
    required Role roleDeLApprobateur,
    required String nom,
    required Role role,
    required String pin,
  }) async {
    if (!PolitiqueDePermissions.autorise(roleDeLApprobateur, Permission.gererUtilisateurs)) {
      return const Echec<Utilisateur>(PermissionRefusee("seul un gerant gere les comptes"));
    }
    if (!ROLES_CREABLES.contains(role)) {
      return const Echec<Utilisateur>(ActionInterdite("le role doit etre vendeur ou magasinier"));
    }
    final nomNettoye = nom.trim();
    if (nomNettoye.isEmpty || nomNettoye.length > LONGUEUR_NOM_MAXIMUM) {
      return const Echec<Utilisateur>(
        UtilisateurInvalide("le nom est obligatoire (120 caracteres au plus)"),
      );
    }
    final pinValide = Pin.creer(pin);
    final erreurPin = pinValide.erreurOuNull;
    if (erreurPin != null) {
      return Echec<Utilisateur>(erreurPin);
    }

    // l'ecran de connexion liste les noms : deux comptes identiques se confondraient
    final existants = await _depotDUtilisateurs.listerTous(boutiqueId);
    final nomEnMinuscules = nomNettoye.toLowerCase();
    for (final existant in existants) {
      if (existant.nom.trim().toLowerCase() == nomEnMinuscules) {
        return const Echec<Utilisateur>(NomDejaUtilise());
      }
    }

    final utilisateur = Utilisateur(
      id: _generateur.suivant(),
      boutiqueId: boutiqueId,
      nom: nomNettoye,
      role: role,
      estActif: true,
    );
    final sel = _hacheur.genererSel();
    final credentiel = Credentiel(
      utilisateurId: utilisateur.id,
      sel: sel,
      empreinte: _hacheur.hacher(
        chiffres: pinValide.valeurOuNull!.chiffres,
        sel: sel,
        iterations: ITERATIONS_PBKDF2_PAR_DEFAUT,
      ),
      iterations: ITERATIONS_PBKDF2_PAR_DEFAUT,
      echecsConsecutifs: 0,
    );
    await _depotDUtilisateurs.creer(
      utilisateur: utilisateur,
      credentiel: credentiel,
      creeLe: _horloge.maintenant(),
    );
    return Succes<Utilisateur>(utilisateur);
  }
}
