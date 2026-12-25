import "package:go_mystock/fonctionnalites/authentification/domaine/entites/credentiel.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/pin.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/utilisateur.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/services/hacheur_de_pin.dart";
import "package:go_mystock/fonctionnalites/configuration/domaine/depots/depot_de_configuration.dart";
import "package:go_mystock/fonctionnalites/configuration/domaine/entites/erreurs_de_configuration.dart";
import "package:go_mystock/noyau/constantes.dart";
import "package:go_mystock/noyau/identifiants/generateur_d_identifiants.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/resultat.dart";

// premiere utilisation : cree la boutique et son gerant avec son code
class ConfigurerBoutique {
  ConfigurerBoutique({
    required DepotDeConfiguration depotDeConfiguration,
    required HacheurDePin hacheur,
    required GenerateurDIdentifiants generateur,
    required Horloge horloge,
  }) : _depotDeConfiguration = depotDeConfiguration,
       _hacheur = hacheur,
       _generateur = generateur,
       _horloge = horloge;

  static const int LONGUEUR_NOM_MAXIMUM = 120;
  static const String NOM_EMPLACEMENT_PAR_DEFAUT = "Boutique";

  final DepotDeConfiguration _depotDeConfiguration;
  final HacheurDePin _hacheur;
  final GenerateurDIdentifiants _generateur;
  final Horloge _horloge;

  Future<Resultat<Utilisateur>> executer({
    required String nomDeBoutique,
    required String nomDuGerant,
    required String pin,
  }) async {
    final boutique = nomDeBoutique.trim();
    final gerantNom = nomDuGerant.trim();
    if (boutique.isEmpty || boutique.length > LONGUEUR_NOM_MAXIMUM) {
      return const Echec<Utilisateur>(
        ConfigurationInvalide("le nom de la boutique est obligatoire (120 caracteres au plus)"),
      );
    }
    if (gerantNom.isEmpty || gerantNom.length > LONGUEUR_NOM_MAXIMUM) {
      return const Echec<Utilisateur>(
        ConfigurationInvalide("votre nom est obligatoire (120 caracteres au plus)"),
      );
    }
    final pinValide = Pin.creer(pin);
    final erreurPin = pinValide.erreurOuNull;
    if (erreurPin != null) {
      return Echec<Utilisateur>(erreurPin);
    }
    if (await _depotDeConfiguration.boutiqueLocale() != null) {
      return const Echec<Utilisateur>(BoutiqueDejaConfiguree());
    }

    final boutiqueId = _generateur.suivant();
    final gerant = Utilisateur(
      id: _generateur.suivant(),
      boutiqueId: boutiqueId,
      nom: gerantNom,
      role: Role.gerant,
      estActif: true,
    );
    final sel = _hacheur.genererSel();
    final credentiel = Credentiel(
      utilisateurId: gerant.id,
      sel: sel,
      empreinte: _hacheur.hacher(
        chiffres: pinValide.valeurOuNull!.chiffres,
        sel: sel,
        iterations: ITERATIONS_PBKDF2_PAR_DEFAUT,
      ),
      iterations: ITERATIONS_PBKDF2_PAR_DEFAUT,
      echecsConsecutifs: 0,
    );
    await _depotDeConfiguration.initialiser(
      boutiqueId: boutiqueId,
      nomDeBoutique: boutique,
      emplacementId: _generateur.suivant(),
      nomDEmplacement: NOM_EMPLACEMENT_PAR_DEFAUT,
      gerant: gerant,
      credentiel: credentiel,
      creeLe: _horloge.maintenant(),
    );
    return Succes<Utilisateur>(gerant);
  }
}
