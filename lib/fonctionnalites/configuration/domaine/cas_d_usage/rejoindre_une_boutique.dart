import "package:go_mystock/fonctionnalites/authentification/domaine/entites/credentiel.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/pin.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/utilisateur.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/services/hacheur_de_pin.dart";
import "package:go_mystock/fonctionnalites/configuration/domaine/cas_d_usage/configurer_boutique.dart";
import "package:go_mystock/fonctionnalites/configuration/domaine/depots/depot_de_configuration.dart";
import "package:go_mystock/fonctionnalites/configuration/domaine/entites/erreurs_de_configuration.dart";
import "package:go_mystock/noyau/constantes.dart";
import "package:go_mystock/noyau/identifiants/generateur_d_identifiants.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/erreur_metier.dart";
import "package:go_mystock/noyau/types/resultat.dart";

// premiere utilisation sur un telephone invite : la boutique existe deja chez le gerant
// on en recree l'image locale avec les memes identifiants, pour que le stock se rejoigne
class RejoindreUneBoutique {
  RejoindreUneBoutique({
    required DepotDeConfiguration depotDeConfiguration,
    required HacheurDePin hacheur,
    required GenerateurDIdentifiants generateur,
    required Horloge horloge,
  }) : _depotDeConfiguration = depotDeConfiguration,
       _hacheur = hacheur,
       _generateur = generateur,
       _horloge = horloge;

  final DepotDeConfiguration _depotDeConfiguration;
  final HacheurDePin _hacheur;
  final GenerateurDIdentifiants _generateur;
  final Horloge _horloge;

  // l'identifiant est choisi avant l'appel au serveur, qui enregistre le compte sous ce nom
  String nouvelIdentifiant() {
    return _generateur.suivant();
  }

  // a appeler avant d'utiliser le code d'invitation : il ne sert qu'une fois, une faute de
  // saisie du nom ou du code secret ne doit pas le brûler
  Future<ErreurMetier?> verifier({required String nomDeLUtilisateur, required String pin}) async {
    final nom = nomDeLUtilisateur.trim();
    if (nom.isEmpty || nom.length > ConfigurerBoutique.LONGUEUR_NOM_MAXIMUM) {
      return const ConfigurationInvalide("votre nom est obligatoire (120 caracteres au plus)");
    }
    final erreurPin = Pin.creer(pin).erreurOuNull;
    if (erreurPin != null) {
      return erreurPin;
    }
    if (await _depotDeConfiguration.boutiqueLocale() != null) {
      return const BoutiqueDejaConfiguree();
    }
    return null;
  }

  Future<Resultat<Utilisateur>> executer({
    required String utilisateurId,
    required String boutiqueId,
    required String emplacementId,
    required String nomDeBoutique,
    required Role role,
    required String nomDeLUtilisateur,
    required String pin,
  }) async {
    final erreur = await verifier(nomDeLUtilisateur: nomDeLUtilisateur, pin: pin);
    if (erreur != null) {
      return Echec<Utilisateur>(erreur);
    }
    final pinValide = Pin.creer(pin).valeurOuNull!;
    final utilisateur = Utilisateur(
      id: utilisateurId,
      boutiqueId: boutiqueId,
      nom: nomDeLUtilisateur.trim(),
      role: role,
      estActif: true,
    );
    final sel = _hacheur.genererSel();
    final credentiel = Credentiel(
      utilisateurId: utilisateur.id,
      sel: sel,
      empreinte: _hacheur.hacher(
        chiffres: pinValide.chiffres,
        sel: sel,
        iterations: ITERATIONS_PBKDF2_PAR_DEFAUT,
      ),
      iterations: ITERATIONS_PBKDF2_PAR_DEFAUT,
      echecsConsecutifs: 0,
    );
    var nomAffiche = nomDeBoutique.trim();
    if (nomAffiche.isEmpty) {
      nomAffiche = "Ma boutique";
    }
    await _depotDeConfiguration.initialiser(
      boutiqueId: boutiqueId,
      nomDeBoutique: nomAffiche,
      emplacementId: emplacementId,
      nomDEmplacement: ConfigurerBoutique.NOM_EMPLACEMENT_PAR_DEFAUT,
      gerant: utilisateur,
      credentiel: credentiel,
      creeLe: _horloge.maintenant(),
    );
    return Succes<Utilisateur>(utilisateur);
  }
}
