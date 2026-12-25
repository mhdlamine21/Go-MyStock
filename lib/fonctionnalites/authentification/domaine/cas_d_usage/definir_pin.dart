import "package:go_mystock/fonctionnalites/authentification/domaine/cas_d_usage/verifier_pin.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/depots/depot_d_authentification.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/credentiel.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/erreurs_d_authentification.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/pin.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/services/hacheur_de_pin.dart";
import "package:go_mystock/noyau/constantes.dart";
import "package:go_mystock/noyau/types/resultat.dart";

// premier pin libre, changement de pin : l'ancien code est exige et soumis au verrouillage
class DefinirPin {
  DefinirPin({
    required DepotDUtilisateurs depotDUtilisateurs,
    required DepotDeCredentiels depotDeCredentiels,
    required HacheurDePin hacheur,
    required VerifierPin verifierPin,
  }) : _depotDUtilisateurs = depotDUtilisateurs,
       _depotDeCredentiels = depotDeCredentiels,
       _hacheur = hacheur,
       _verifierPin = verifierPin;

  final DepotDUtilisateurs _depotDUtilisateurs;
  final DepotDeCredentiels _depotDeCredentiels;
  final HacheurDePin _hacheur;
  final VerifierPin _verifierPin;

  Future<Resultat<void>> executer({
    required String utilisateurId,
    required String nouveauPin,
    String? ancienPin,
  }) async {
    final pin = Pin.creer(nouveauPin);
    final erreurPin = pin.erreurOuNull;
    if (erreurPin != null) {
      return Echec<void>(erreurPin);
    }

    final utilisateur = await _depotDUtilisateurs.trouver(utilisateurId);
    if (utilisateur == null) {
      return const Echec<void>(UtilisateurIntrouvable());
    }
    if (!utilisateur.estActif) {
      return const Echec<void>(UtilisateurInactif());
    }

    final existant = await _depotDeCredentiels.trouver(utilisateurId);
    if (existant != null) {
      if (ancienPin == null) {
        return const Echec<void>(AncienPinRequis());
      }
      final verification = await _verifierPin.executer(
        utilisateurId: utilisateurId,
        pin: ancienPin,
      );
      final erreurVerification = verification.erreurOuNull;
      if (erreurVerification != null) {
        return Echec<void>(erreurVerification);
      }
    }

    final sel = _hacheur.genererSel();
    final chiffres = pin.valeurOuNull!.chiffres;
    final empreinte = _hacheur.hacher(
      chiffres: chiffres,
      sel: sel,
      iterations: ITERATIONS_PBKDF2_PAR_DEFAUT,
    );
    await _depotDeCredentiels.enregistrer(
      Credentiel(
        utilisateurId: utilisateurId,
        sel: sel,
        empreinte: empreinte,
        iterations: ITERATIONS_PBKDF2_PAR_DEFAUT,
        echecsConsecutifs: 0,
      ),
    );
    return const Succes<void>(null);
  }
}
