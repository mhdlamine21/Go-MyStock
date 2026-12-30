import "dart:async";

import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/authentification/donnees/memoire_du_code_pin.dart";

import "package:go_mystock/fonctionnalites/authentification/domaine/depots/service_d_authentification_cloud.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/credentiel.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/pin.dart";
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
    unawaited(_validerSiComplet());
  }

  Future<void> _validerSiComplet() async {
    final utilisateur = state.utilisateurChoisi;
    if (utilisateur == null) {
      return;
    }
    try {
      final longueur = await ref.read(fournisseurMemoireDuCodePin).longueur(utilisateur.id);
      if (longueur == state.chiffresSaisis.length) {
        await valider();
      }
    } on Object {
      // sans memoire, le bouton de validation reste disponible
    }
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
    try {
      await ref
          .read(fournisseurMemoireDuCodePin)
          .retenir(utilisateur.id, state.chiffresSaisis.length);
    } on Object {
      // la connexion ne doit pas dependre de ce confort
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

  // inscription gerant en ligne (email ou mot de passe) + boutique locale et WriteBatch Firestore
  Future<void> inscrireGerantCloud({
    required String email,
    required String motDePasse,
    required String nomDeBoutique,
    required String nomDuGerant,
    required String pin,
  }) async {
    if (state.estEnVerification) {
      return;
    }
    state = state.copier(estEnVerification: true, effacerErreur: true);
    final erreurLocale = await _validerConfigurationLocale(
      nomDeBoutique: nomDeBoutique,
      nomDuGerant: nomDuGerant,
      pin: pin,
    );
    if (erreurLocale != null) {
      state = state.copier(estEnVerification: false, messageDErreur: erreurLocale);
      return;
    }

    final configuration = ref.read(fournisseurDepotDeConfiguration);
    final boutiqueId = await configuration.boutiqueLocale() ??
        ref.read(fournisseurGenerateurDIdentifiants).suivant();

    final resultatCloud = await ref.read(fournisseurServiceAuthentificationCloud).inscrireGerant(
      email: email,
      motDePasse: motDePasse,
      boutiqueId: boutiqueId,
      nomDeBoutique: nomDeBoutique,
      nomDuGerant: nomDuGerant,
    );
    final erreurCloud = resultatCloud.erreurOuNull;
    if (erreurCloud != null) {
      state = state.copier(
        estEnVerification: false,
        messageDErreur: MessagesDeConnexion.pourErreur(
          erreurCloud,
          maintenant: ref.read(fournisseurHorloge).maintenant(),
        ),
      );
      return;
    }

    await _finaliserCreationLocaleEtOuvrir(
      compte: resultatCloud.valeurOuNull!,
      nomDeBoutique: nomDeBoutique,
      pin: pin,
    );
  }

  Future<void> connecterParGoogle({
    required String nomDeBoutique,
    required String nomDuGerant,
    required String pin,
  }) async {
    if (state.estEnVerification) {
      return;
    }
    state = state.copier(estEnVerification: true, effacerErreur: true);
    final service = ref.read(fournisseurServiceAuthentificationCloud);
    final resultat = await service.connecterParGoogle();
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
    final issue = resultat.valeurOuNull!;
    if (issue is ConnexionGoogleAnnulee) {
      state = state.copier(estEnVerification: false);
      return;
    }
    if (issue is ConnexionGoogleReussie) {
      await _ouvrirOuReconfigurerLocal(issue.compte, pin: pin);
      return;
    }
    final premier = issue as PremierAccesGoogle;
    final nomFinal = _premierNonVide(nomDuGerant, premier.nomAffiche);
    final erreurLocale = await _validerConfigurationLocale(
      nomDeBoutique: nomDeBoutique,
      nomDuGerant: nomFinal,
      pin: pin,
    );
    if (erreurLocale != null) {
      state = state.copier(estEnVerification: false, messageDErreur: erreurLocale);
      return;
    }
    final boutiqueId = ref.read(fournisseurGenerateurDIdentifiants).suivant();
    final finalisation = await service.finaliserInscriptionGoogle(
      uid: premier.uid,
      email: premier.email,
      boutiqueId: boutiqueId,
      nomDeBoutique: nomDeBoutique,
      nomDuGerant: nomFinal,
    );
    final erreurFinalisation = finalisation.erreurOuNull;
    if (erreurFinalisation != null) {
      state = state.copier(
        estEnVerification: false,
        messageDErreur: MessagesDeConnexion.pourErreur(
          erreurFinalisation,
          maintenant: ref.read(fournisseurHorloge).maintenant(),
        ),
      );
      return;
    }
    await _finaliserCreationLocaleEtOuvrir(
      compte: finalisation.valeurOuNull!,
      nomDeBoutique: nomDeBoutique,
      pin: pin,
    );
  }

  Future<String?> _validerConfigurationLocale({
    required String nomDeBoutique,
    required String nomDuGerant,
    required String pin,
  }) async {
    if (nomDeBoutique.trim().isEmpty || nomDuGerant.trim().isEmpty) {
      return "Renseignez le nom de la boutique et votre nom.";
    }
    final erreurPin = Pin.creer(pin).erreurOuNull;
    if (erreurPin != null) {
      return MessagesDeConnexion.pourErreur(
        erreurPin,
        maintenant: ref.read(fournisseurHorloge).maintenant(),
      );
    }
    return null;
  }

  Future<void> _finaliserCreationLocaleEtOuvrir({
    required CompteCloud compte,
    required String nomDeBoutique,
    required String pin,
  }) async {
    final pinValide = Pin.creer(pin).valeurOuNull!;
    final hacheur = ref.read(fournisseurHacheurDePin);
    final sel = hacheur.genererSel();
    final utilisateur = Utilisateur(
      id: compte.uid,
      boutiqueId: compte.boutiqueId,
      nom: compte.nom,
      role: compte.role,
      estActif: compte.estActif,
    );
    final credentiel = Credentiel(
      utilisateurId: utilisateur.id,
      sel: sel,
      empreinte: hacheur.hacher(
        chiffres: pinValide.chiffres,
        sel: sel,
        iterations: ITERATIONS_PBKDF2_PAR_DEFAUT,
      ),
      iterations: ITERATIONS_PBKDF2_PAR_DEFAUT,
      echecsConsecutifs: 0,
    );
    final emplacementId = ref.read(fournisseurGenerateurDIdentifiants).suivant();
    await ref.read(fournisseurDepotDeConfiguration).initialiser(
      boutiqueId: compte.boutiqueId,
      nomDeBoutique: nomDeBoutique.trim(),
      emplacementId: emplacementId,
      nomDEmplacement: "Boutique",
      gerant: utilisateur,
      credentiel: credentiel,
      creeLe: ref.read(fournisseurHorloge).maintenant(),
    );
    await _ouvrirSession(utilisateur);
  }

  Future<void> _ouvrirOuReconfigurerLocal(CompteCloud compte, {required String pin}) async {
    final depot = ref.read(fournisseurDepotDUtilisateurs);
    final existant = await depot.trouver(compte.uid);
    if (existant != null) {
      await _ouvrirSession(existant);
      return;
    }
    await _finaliserCreationLocaleEtOuvrir(
      compte: compte,
      nomDeBoutique: "Ma boutique",
      pin: pin,
    );
  }

  static String _premierNonVide(String a, String b) {
    if (a.trim().isNotEmpty) {
      return a.trim();
    }
    return b.trim();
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
