import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/authentification/domaine/entites/utilisateur.dart";
import "package:go_mystock/fonctionnalites/authentification/presentation/etat_de_connexion.dart";
import "package:go_mystock/fonctionnalites/authentification/presentation/messages_de_connexion.dart";
import "package:go_mystock/noyau/constantes.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/injection/delai_d_inactivite.dart";
import "package:go_mystock/noyau/securite/session_de_travail.dart";

// orchestre la connexion : les regles (verrouillage, hachage) restent dans les cas d'usage
class ControleurDeConnexion extends Notifier<EtatDeConnexion> {
  @override
  EtatDeConnexion build() {
    return const EtatDeConnexion();
  }

  Future<void> demarrer() async {
    final configuration = ref.read(fournisseurDepotDeConfiguration);
    final boutiqueId = await configuration.boutiqueLocale();
    if (boutiqueId == null) {
      state = const EtatDeConnexion(phase: PhaseDeConnexion.configuration);
      return;
    }
    final depot = ref.read(fournisseurDepotDUtilisateurs);
    final utilisateurs = await depot.listerActifs(boutiqueId);
    final sansCode = await depot.identifiantsSansCode(boutiqueId);
    if (utilisateurs.length == 1 && !sansCode.contains(utilisateurs.first.id)) {
      state = EtatDeConnexion(
        phase: PhaseDeConnexion.saisieDuPin,
        utilisateurs: utilisateurs,
        identifiantsSansCode: sansCode,
        utilisateurChoisi: utilisateurs.first,
      );
      return;
    }
    state = EtatDeConnexion(
      phase: PhaseDeConnexion.choixUtilisateur,
      utilisateurs: utilisateurs,
      identifiantsSansCode: sansCode,
    );
  }

  void choisir(Utilisateur utilisateur) {
    // le code ne voyage jamais : un compte recu d'un autre telephone attend le gerant
    if (state.identifiantsSansCode.contains(utilisateur.id)) {
      state = state.copier(
        messageDErreur: "Le code de ${utilisateur.nom} n'est pas encore défini sur ce téléphone. "
            "Demandez au gérant (Menu, Équipe, nouveau code).",
      );
      return;
    }
    state = state.copier(
      phase: PhaseDeConnexion.saisieDuPin,
      utilisateurChoisi: utilisateur,
      chiffresSaisis: "",
      effacerErreur: true,
    );
  }

  void changerDeCompte() {
    state = state.copier(
      phase: PhaseDeConnexion.choixUtilisateur,
      effacerUtilisateur: true,
      chiffresSaisis: "",
      effacerErreur: true,
    );
  }

  void ajouterChiffre(String chiffre) {
    if (state.estEnVerification || state.chiffresSaisis.length >= LONGUEUR_PIN_MAXIMUM) {
      return;
    }
    state = state.copier(chiffresSaisis: state.chiffresSaisis + chiffre, effacerErreur: true);
  }

  void effacerUnChiffre() {
    final saisie = state.chiffresSaisis;
    if (state.estEnVerification || saisie.isEmpty) {
      return;
    }
    state = state.copier(chiffresSaisis: saisie.substring(0, saisie.length - 1));
  }

  Future<void> valider() async {
    final utilisateur = state.utilisateurChoisi;
    if (utilisateur == null || state.estEnVerification) {
      return;
    }
    if (state.chiffresSaisis.length < LONGUEUR_PIN_MINIMUM) {
      state = state.copier(messageDErreur: "Saisissez au moins 4 chiffres.");
      return;
    }
    state = state.copier(estEnVerification: true, effacerErreur: true);
    final resultat = await ref.read(fournisseurVerifierPin).executer(
      utilisateurId: utilisateur.id,
      pin: state.chiffresSaisis,
    );
    final erreur = resultat.erreurOuNull;
    if (erreur != null) {
      // un code faux est toujours efface : on ne laisse rien a corriger a l'ecran
      state = state.copier(
        estEnVerification: false,
        chiffresSaisis: "",
        messageDErreur: MessagesDeConnexion.pourErreur(
          erreur,
          maintenant: ref.read(fournisseurHorloge).maintenant(),
        ),
      );
      return;
    }
    await _ouvrirSession(utilisateur);
  }

  Future<void> configurer({
    required String nomDeBoutique,
    required String nomDuGerant,
    required String pin,
  }) async {
    if (state.estEnVerification) {
      return;
    }
    state = state.copier(estEnVerification: true, effacerErreur: true);
    final resultat = await ref.read(fournisseurConfigurerBoutique).executer(
      nomDeBoutique: nomDeBoutique,
      nomDuGerant: nomDuGerant,
      pin: pin,
    );
    final erreur = resultat.erreurOuNull;
    if (erreur != null) {
      state = state.copier(
        estEnVerification: false,
        messageDErreur: MessagesDeConnexion.pourErreur(
          erreur,
          maintenant: ref.read(fournisseurHorloge).maintenant(),
        ),
      );
      return;
    }
    // le gerant vient de definir son code : on l'ouvre sans le lui redemander
    await _ouvrirSession(resultat.valeurOuNull!);
  }

  Future<void> _ouvrirSession(Utilisateur utilisateur) async {
    final configuration = ref.read(fournisseurDepotDeConfiguration);
    final emplacementId = await configuration.emplacementPrincipal(utilisateur.boutiqueId);
    if (emplacementId == null) {
      state = state.copier(
        estEnVerification: false,
        chiffresSaisis: "",
        messageDErreur: "Cette boutique n'a pas d'emplacement. Réinstallez l'application.",
      );
      return;
    }
    ref.read(fournisseurSession.notifier).ouvrir(
      SessionDeTravail(
        utilisateurId: utilisateur.id,
        nomAffiche: utilisateur.nom,
        role: utilisateur.role,
        boutiqueId: utilisateur.boutiqueId,
        emplacementId: emplacementId,
      ),
    );
    await ref.read(fournisseurDelaiDInactivite.notifier).charger(utilisateur.boutiqueId);
    state = const EtatDeConnexion();
  }
}

final fournisseurControleurDeConnexion = NotifierProvider<ControleurDeConnexion, EtatDeConnexion>(
  ControleurDeConnexion.new,
);
