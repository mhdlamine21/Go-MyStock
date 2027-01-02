import "dart:async";

import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/authentification/donnees/memoire_du_code_pin.dart";
import "package:go_mystock/fonctionnalites/authentification/donnees/service_biometrie.dart";

import "package:go_mystock/fonctionnalites/authentification/domaine/depots/service_d_authentification_cloud.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/credentiel.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/pin.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/utilisateur.dart";
import "package:go_mystock/fonctionnalites/authentification/presentation/etat_de_connexion.dart";
import "package:go_mystock/fonctionnalites/authentification/presentation/messages_de_connexion.dart";
import "package:go_mystock/fonctionnalites/configuration/presentation/prix_automatique.dart";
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

  Future<void> ouvrirParBiometrie({bool silencieuxSiEchec = false}) async {
    final utilisateur = state.utilisateurChoisi;
    if (utilisateur == null || state.estEnVerification) {
      return;
    }
    state = state.copier(estEnVerification: true, effacerErreur: true);
    // relit la base locale pour bloquer un compte desactive depuis la derniere synchro
    final actuel = await ref.read(fournisseurDepotDUtilisateurs).trouver(utilisateur.id);
    if (actuel == null || !actuel.estActif) {
      state = state.copier(
        estEnVerification: false,
        messageDErreur: "Ce compte est désactivé. Demandez au gérant.",
      );
      return;
    }
    final ok = await ref.read(fournisseurServiceBiometrie).verifierPour(actuel.id);
    if (!ok) {
      if (silencieuxSiEchec) {
        state = state.copier(estEnVerification: false);
        return;
      }
      state = state.copier(
        estEnVerification: false,
        messageDErreur: "Vérification impossible. Utilisez votre code secret.",
      );
      return;
    }
    await _ouvrirSession(actuel);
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

  // cree le compte email avec lien de verification ou reprend un compte incomplet
  Future<void> commencerInscriptionEmail({
    required String email,
    required String motDePasse,
    required String confirmation,
  }) async {
    if (state.estEnVerification) {
      return;
    }
    final emailPropre = email.trim();
    if (emailPropre.isEmpty) {
      _signaler("Saisissez votre adresse e-mail.");
      return;
    }
    if (motDePasse.length < 6) {
      _signaler("Le mot de passe doit contenir au moins 6 caractères.");
      return;
    }
    if (motDePasse != confirmation) {
      _signaler("Les deux mots de passe ne sont pas identiques.");
      return;
    }
    state = state.copier(estEnVerification: true, effacerErreur: true, effacerInfo: true);
    try {
      final resultat = await ref
          .read(fournisseurServiceAuthentificationCloud)
          .preparerInscriptionEmail(email: emailPropre, motDePasse: motDePasse);
      final erreur = resultat.erreurOuNull;
      if (erreur != null) {
        _signaler(
          MessagesDeConnexion.pourErreur(
            erreur,
            maintenant: ref.read(fournisseurHorloge).maintenant(),
          ),
        );
        return;
      }
      final issue = resultat.valeurOuNull;
      if (issue is VerificationEmailRequise) {
        _identiteBoutiqueEnAttente = _IdentiteBoutiqueEnAttente(
          uid: issue.uid,
          email: issue.email,
          nomAffiche: "",
        );
        state = state.copier(
          phase: PhaseDeConnexion.verificationEmail,
          emailEnAttente: issue.email,
          estEnVerification: false,
          effacerErreur: true,
          messageDInfo: "Un lien de vérification vient d'être envoyé.",
        );
        return;
      }
      if (issue is EmailPretPourBoutique) {
        _identiteBoutiqueEnAttente = _IdentiteBoutiqueEnAttente(
          uid: issue.uid,
          email: issue.email,
          nomAffiche: issue.nomAffiche,
        );
        state = state.copier(
          phase: PhaseDeConnexion.detailsBoutique,
          emailEnAttente: issue.email,
          nomPropose: issue.nomAffiche,
          estEnVerification: false,
          effacerErreur: true,
          effacerInfo: true,
        );
        return;
      }
      if (issue is CompteEmailExistant) {
        await _apresConnexion(issue.compte, codeOublie: false);
        return;
      }
      _signaler("Impossible de continuer l'inscription. Réessayez.");
    } on Object {
      _signaler("La création du compte a échoué. Vérifiez Internet et réessayez.");
    }
  }

  Future<void> verifierLienEmail() async {
    if (state.estEnVerification) {
      return;
    }
    state = state.copier(estEnVerification: true, effacerErreur: true, effacerInfo: true);
    try {
      final resultat = await ref
          .read(fournisseurServiceAuthentificationCloud)
          .verifierEmailActuel();
      final erreur = resultat.erreurOuNull;
      if (erreur != null) {
        _signaler(
          MessagesDeConnexion.pourErreur(
            erreur,
            maintenant: ref.read(fournisseurHorloge).maintenant(),
          ),
        );
        return;
      }
      final verifie = resultat.valeurOuNull ?? false;
      if (!verifie) {
        _signaler("Votre e-mail n'est pas encore vérifié. Ouvrez le lien reçu puis réessayez.");
        return;
      }
      state = state.copier(
        phase: PhaseDeConnexion.detailsBoutique,
        estEnVerification: false,
        effacerErreur: true,
        effacerInfo: true,
      );
    } on Object {
      _signaler("Impossible de vérifier votre e-mail. Vérifiez Internet et réessayez.");
    }
  }

  Future<void> renvoyerLienEmail() async {
    if (state.estEnVerification) {
      return;
    }
    state = state.copier(estEnVerification: true, effacerErreur: true, effacerInfo: true);
    try {
      final resultat = await ref
          .read(fournisseurServiceAuthentificationCloud)
          .renvoyerEmailDeVerification();
      final erreur = resultat.erreurOuNull;
      if (erreur != null) {
        _signaler(
          MessagesDeConnexion.pourErreur(
            erreur,
            maintenant: ref.read(fournisseurHorloge).maintenant(),
          ),
        );
        return;
      }
      state = state.copier(
        estEnVerification: false,
        messageDInfo: "Un nouveau lien a été envoyé à votre adresse e-mail.",
      );
    } on Object {
      _signaler("Impossible de renvoyer le lien. Vérifiez Internet et réessayez.");
    }
  }

  Future<void> annulerInscription() async {
    _identiteBoutiqueEnAttente = null;
    try {
      await ref.read(fournisseurServiceAuthentificationCloud).deconnecter();
    } on Object {
      // revenir a l'ecran precedent meme si la deconnexion echoue
    }
    state = const EtatDeConnexion(phase: PhaseDeConnexion.configuration);
  }

  Future<void> finaliserInscription({
    required String nomDeBoutique,
    required String nomDuGerant,
    required String pin,
    required String confirmationPin,
  }) async {
    final identite = _identiteBoutiqueEnAttente;
    if (identite == null || state.estEnVerification) {
      if (identite == null) {
        _signaler("Votre session d'inscription a expiré. Recommencez.");
      }
      return;
    }
    final boutique = nomDeBoutique.trim();
    final nom = nomDuGerant.trim();
    if (boutique.isEmpty || nom.isEmpty) {
      _signaler("Renseignez le nom de la boutique et votre nom.");
      return;
    }
    final erreurPin = Pin.creer(pin).erreurOuNull;
    if (erreurPin != null) {
      _signaler(
        MessagesDeConnexion.pourErreur(
          erreurPin,
          maintenant: ref.read(fournisseurHorloge).maintenant(),
        ),
      );
      return;
    }
    if (pin != confirmationPin) {
      _signaler("Les deux codes secrets ne sont pas identiques.");
      return;
    }
    state = state.copier(estEnVerification: true, effacerErreur: true, effacerInfo: true);
    try {
      final boutiqueId = ref.read(fournisseurGenerateurDIdentifiants).suivant();
      final finalisation = await ref
          .read(fournisseurServiceAuthentificationCloud)
          .finaliserInscriptionGoogle(
            uid: identite.uid,
            email: identite.email,
            boutiqueId: boutiqueId,
            nomDeBoutique: boutique,
            nomDuGerant: nom,
          );
      final erreurFinalisation = finalisation.erreurOuNull;
      if (erreurFinalisation != null) {
        _signaler(
          MessagesDeConnexion.pourErreur(
            erreurFinalisation,
            maintenant: ref.read(fournisseurHorloge).maintenant(),
          ),
        );
        return;
      }
      final compte = finalisation.valeurOuNull;
      if (compte == null) {
        _signaler("Impossible de créer la boutique. Réessayez.");
        return;
      }
      _identiteBoutiqueEnAttente = null;
      await _finaliserCreationLocaleEtOuvrir(
        compte: compte,
        nomDeBoutique: boutique,
        pin: pin,
      );
    } on Object {
      _signaler("La création de la boutique a échoué. Réessayez.");
    }
  }

  // Google d'abord : compte existant -> connexion ; nouveau compte -> etape C
  Future<void> connecterParGoogle({
    required String nomDeBoutique,
    required String nomDuGerant,
    required String pin,
  }) async {
    if (state.estEnVerification) {
      return;
    }
    state = state.copier(estEnVerification: true, effacerErreur: true, effacerInfo: true);
    try {
      final service = ref.read(fournisseurServiceAuthentificationCloud);
      final resultat = await service.connecterParGoogle();
      final erreur = resultat.erreurOuNull;
      if (erreur != null) {
        _signaler(
          MessagesDeConnexion.pourErreur(
            erreur,
            maintenant: ref.read(fournisseurHorloge).maintenant(),
          ),
        );
        return;
      }
      final issue = resultat.valeurOuNull;
      if (issue is ConnexionGoogleAnnulee) {
        state = state.copier(estEnVerification: false);
        return;
      }
      if (issue is ConnexionGoogleReussie) {
        await _apresConnexion(issue.compte, codeOublie: false);
        return;
      }
      if (issue is PremierAccesGoogle) {
        _identiteBoutiqueEnAttente = _IdentiteBoutiqueEnAttente(
          uid: issue.uid,
          email: issue.email,
          nomAffiche: _premierNonVide(nomDuGerant, issue.nomAffiche),
        );
        state = state.copier(
          phase: PhaseDeConnexion.detailsBoutique,
          emailEnAttente: issue.email,
          nomPropose: _premierNonVide(nomDuGerant, issue.nomAffiche),
          estEnVerification: false,
          effacerErreur: true,
          effacerInfo: true,
        );
        return;
      }
      _signaler("La connexion Google a échoué. Utilisez votre e-mail.");
    } on Object {
      _signaler("La connexion Google a échoué. Utilisez votre e-mail.");
    }
  }

  CompteCloud? _compteEnAttente;
  _IdentiteBoutiqueEnAttente? _identiteBoutiqueEnAttente;

  Future<void> seConnecterParEmail({
    required String email,
    required String motDePasse,
    bool codeOublie = false,
  }) async {
    if (state.estEnVerification) {
      return;
    }
    state = state.copier(estEnVerification: true, effacerErreur: true);
    try {
      final resultat = await ref
          .read(fournisseurServiceAuthentificationCloud)
          .connecterParEmail(email: email, motDePasse: motDePasse);
      final erreur = resultat.erreurOuNull;
      if (erreur != null) {
        _signaler(MessagesDeConnexion.pourErreur(
          erreur,
          maintenant: ref.read(fournisseurHorloge).maintenant(),
        ));
        return;
      }
      await _apresConnexion(resultat.valeurOuNull!, codeOublie: codeOublie);
    } on Object {
      _signaler("La connexion a échoué. Vérifiez Internet et réessayez.");
    }
  }

  Future<void> seConnecterParGoogle({bool codeOublie = false}) async {
    if (state.estEnVerification) {
      return;
    }
    state = state.copier(estEnVerification: true, effacerErreur: true);
    try {
      final resultat =
          await ref.read(fournisseurServiceAuthentificationCloud).connecterParGoogle();
      final issue = resultat.valeurOuNull;
      if (issue is ConnexionGoogleReussie) {
        await _apresConnexion(issue.compte, codeOublie: codeOublie);
      } else if (issue is ConnexionGoogleAnnulee) {
        state = state.copier(estEnVerification: false);
      } else if (issue is PremierAccesGoogle) {
        _signaler("Aucune boutique pour ce compte. Touchez « Créer un compte ».");
      } else {
        _signaler("La connexion Google a échoué.");
      }
    } on Object {
      _signaler("La connexion Google a échoué.");
    }
  }

  Future<void> definirNouveauCode(String pin) async {
    final compte = _compteEnAttente;
    if (compte == null || state.estEnVerification) {
      return;
    }
    final valide = Pin.creer(pin).valeurOuNull;
    if (valide == null) {
      _signaler("Le code doit avoir 4 à 6 chiffres.");
      return;
    }
    state = state.copier(estEnVerification: true, effacerErreur: true);
    final existant = await ref.read(fournisseurDepotDUtilisateurs).trouver(compte.uid);
    if (existant == null) {
      await _finaliserCreationLocaleEtOuvrir(
        compte: compte,
        nomDeBoutique: "Ma boutique",
        pin: pin,
      );
    } else {
      final hacheur = ref.read(fournisseurHacheurDePin);
      final sel = hacheur.genererSel();
      await ref.read(fournisseurDepotDeCredentiels).enregistrer(
            Credentiel(
              utilisateurId: existant.id,
              sel: sel,
              empreinte: hacheur.hacher(
                chiffres: valide.chiffres,
                sel: sel,
                iterations: ITERATIONS_PBKDF2_PAR_DEFAUT,
              ),
              iterations: ITERATIONS_PBKDF2_PAR_DEFAUT,
              echecsConsecutifs: 0,
            ),
          );
      await _ouvrirSession(existant);
    }
    _compteEnAttente = null;
  }

  Future<void> _apresConnexion(CompteCloud compte, {required bool codeOublie}) async {
    final choisi = state.utilisateurChoisi;
    if (codeOublie && choisi?.id != compte.uid) {
      _signaler("Ce compte ne correspond pas à cet utilisateur.");
      return;
    }
    final existant = await ref.read(fournisseurDepotDUtilisateurs).trouver(compte.uid);
    if (existant != null && !codeOublie) {
      await _ouvrirSession(existant);
      return;
    }
    _compteEnAttente = compte;
    state = state.copier(
      phase: PhaseDeConnexion.nouveauCode,
      estEnVerification: false,
      chiffresSaisis: "",
    );
  }

  void _signaler(String message) {
    state = state.copier(estEnVerification: false, messageDErreur: message);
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
    final pinValide = Pin.creer(pin).valeurOuNull;
    if (pinValide == null) {
      _signaler("Le code secret doit contenir 4 à 6 chiffres et ne pas être trop simple.");
      return;
    }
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

  static String _premierNonVide(String a, String b) {
    if (a.trim().isNotEmpty) {
      return a.trim();
    }
    return b.trim();
  }

  Future<void> _ouvrirSession(Utilisateur utilisateur) async {
    if (!utilisateur.estActif) {
      state = state.copier(
        estEnVerification: false,
        chiffresSaisis: "",
        messageDErreur: "Ce compte est désactivé. Demandez au gérant.",
      );
      return;
    }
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
    await ref.read(fournisseurPrixAutomatique.notifier).charger(utilisateur.boutiqueId);
    state = const EtatDeConnexion();
  }
}

class _IdentiteBoutiqueEnAttente {
  const _IdentiteBoutiqueEnAttente({
    required this.uid,
    required this.email,
    required this.nomAffiche,
  });

  final String uid;
  final String email;
  final String nomAffiche;
}

final fournisseurControleurDeConnexion = NotifierProvider<ControleurDeConnexion, EtatDeConnexion>(
  ControleurDeConnexion.new,
);
