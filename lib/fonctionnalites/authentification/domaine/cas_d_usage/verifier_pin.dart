import "package:go_mystock/fonctionnalites/authentification/domaine/depots/depot_d_authentification.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/credentiel.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/erreurs_d_authentification.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/utilisateur.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/services/hacheur_de_pin.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/services/politique_de_verrouillage.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/resultat.dart";

class VerifierPin {
  VerifierPin({
    required DepotDUtilisateurs depotDUtilisateurs,
    required DepotDeCredentiels depotDeCredentiels,
    required HacheurDePin hacheur,
    required Horloge horloge,
  }) : _depotDUtilisateurs = depotDUtilisateurs,
       _depotDeCredentiels = depotDeCredentiels,
       _hacheur = hacheur,
       _horloge = horloge;

  final DepotDUtilisateurs _depotDUtilisateurs;
  final DepotDeCredentiels _depotDeCredentiels;
  final HacheurDePin _hacheur;
  final Horloge _horloge;

  Future<Resultat<Utilisateur>> executer({
    required String utilisateurId,
    required String pin,
  }) async {
    final utilisateur = await _depotDUtilisateurs.trouver(utilisateurId);
    if (utilisateur == null) {
      return const Echec<Utilisateur>(UtilisateurIntrouvable());
    }
    if (!utilisateur.estActif) {
      return const Echec<Utilisateur>(UtilisateurInactif());
    }
    final credentiel = await _depotDeCredentiels.trouver(utilisateurId);
    if (credentiel == null) {
      return const Echec<Utilisateur>(CredentielAbsent());
    }

    final maintenant = _horloge.maintenant();
    if (credentiel.estVerrouille(maintenant)) {
      return Echec<Utilisateur>(CompteVerrouille(deverrouilleLe: credentiel.verrouilleJusqua!));
    }

    // un format invalide compte comme un echec : on ne laisse pas sonder le systeme
    final estCorrect = _hacheur.verifier(
      chiffres: pin,
      sel: credentiel.sel,
      iterations: credentiel.iterations,
      empreinteAttendue: credentiel.empreinte,
    );
    if (estCorrect) {
      if (credentiel.echecsConsecutifs > 0) {
        await _depotDeCredentiels.enregistrer(credentiel.remisAZero());
      }
      return Succes<Utilisateur>(utilisateur);
    }
    return _enregistrerEchec(credentiel, maintenant);
  }

  Future<Resultat<Utilisateur>> _enregistrerEchec(
    Credentiel credentiel,
    DateTime maintenant,
  ) async {
    final echecs = credentiel.echecsConsecutifs + 1;
    final duree = PolitiqueDeVerrouillage.dureeDeVerrouillage(echecs);
    DateTime? fin;
    if (duree != null) {
      fin = maintenant.add(duree);
    }
    await _depotDeCredentiels.enregistrer(
      credentiel.avecEchec(echecs: echecs, verrouilleJusqua: fin),
    );
    if (fin != null) {
      return Echec<Utilisateur>(CompteVerrouille(deverrouilleLe: fin));
    }
    return Echec<Utilisateur>(
      PinIncorrect(essaisRestants: PolitiqueDeVerrouillage.essaisRestants(echecs)),
    );
  }
}
