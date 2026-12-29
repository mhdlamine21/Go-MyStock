import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/identite_serveur.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/passerelle_d_identite.dart";

// relie ce telephone a la boutique cote serveur, sans jamais envoyer de code de connexion local
class EnrolerLAppareil {
  EnrolerLAppareil({required IdentiteServeur identite, required PasserelleDIdentite passerelle})
    : _identite = identite,
      _passerelle = passerelle;

  final IdentiteServeur _identite;
  final PasserelleDIdentite _passerelle;

  // premier telephone : le gerant ouvre la boutique avec un vrai compte
  Future<void> ouvrirLaBoutique({
    required String courriel,
    required String motDePasse,
    required bool estNouveauCompte,
    required String boutiqueId,
    required String emplacementId,
    required String nomDeBoutique,
    required String nomAppareil,
    required String utilisateurId,
    required String nomUtilisateur,
  }) async {
    await _identite.connecterLeGerant(
      courriel: courriel,
      motDePasse: motDePasse,
      estNouveauCompte: estNouveauCompte,
    );
    await _passerelle.ouvrirLaBoutique(
      boutiqueId: boutiqueId,
      emplacementId: emplacementId,
      nomDeBoutique: nomDeBoutique,
      nomAppareil: nomAppareil,
      utilisateurId: utilisateurId,
      nomUtilisateur: nomUtilisateur,
    );
  }

  // autres telephones : le code donne par le gerant fixe le role maximal de l'appareil
  Future<AppareilRejoint> rejoindre({
    required String code,
    required String nomAppareil,
    required String utilisateurId,
    required String nomUtilisateur,
  }) async {
    await _identite.connecterEnAnonyme();
    try {
      return await _passerelle.rejoindre(
        code: code.trim(),
        nomAppareil: nomAppareil,
        utilisateurId: utilisateurId,
        nomUtilisateur: nomUtilisateur,
      );
    } on RefusDIdentite {
      // un compte anonyme sans boutique ne sert a rien : on repart de zero au prochain essai
      await _identite.deconnecter();
      rethrow;
    }
  }
}
