import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/authentification/domaine/entites/action_sensible.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/utilisateur.dart";
import "package:go_mystock/fonctionnalites/authentification/presentation/messages_de_connexion.dart";
import "package:go_mystock/fonctionnalites/utilisateurs/presentation/etat_des_utilisateurs.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/types/erreur_metier.dart";

// comptes de l'equipe : chaque action sensible redemande le code du gerant
class ControleurDesUtilisateurs extends Notifier<EtatDesUtilisateurs> {
  @override
  EtatDesUtilisateurs build() {
    return const EtatDesUtilisateurs();
  }

  Future<void> charger() async {
    final session = ref.read(fournisseurSession);
    if (session == null) {
      return;
    }
    final depot = ref.read(fournisseurDepotDUtilisateurs);
    final utilisateurs = await depot.listerTous(session.boutiqueId);
    final sansCode = await depot.identifiantsSansCode(session.boutiqueId);
    state = state.copier(
      utilisateurs: utilisateurs,
      identifiantsSansCode: sansCode,
      estEnChargement: false,
    );
  }

  void effacerMessages() {
    state = state.copier(effacerMessages: true);
  }

  // les trois actions rendent null quand tout va bien, sinon le message de la feuille
  Future<String?> creer({
    required String nom,
    required Role role,
    required String pin,
    required String pinDuGerant,
  }) async {
    final session = ref.read(fournisseurSession);
    if (session == null) {
      return "Session fermée. Reconnectez-vous.";
    }
    final erreurDApprobation = await _approuver(pinDuGerant);
    if (erreurDApprobation != null) {
      return erreurDApprobation;
    }
    final resultat = await ref.read(fournisseurCreerUtilisateur).executer(
      boutiqueId: session.boutiqueId,
      roleDeLApprobateur: session.role,
      nom: nom,
      role: role,
      pin: pin,
    );
    final erreur = resultat.erreurOuNull;
    if (erreur != null) {
      return _messagePourErreur(erreur);
    }
    state = state.copier(
      effacerMessages: true,
      messageDeSucces: "Compte de ${resultat.valeurOuNull!.nom} créé",
    );
    await charger();
    return null;
  }

  Future<String?> changerLeStatut({
    required Utilisateur utilisateur,
    required bool estActif,
    required String pinDuGerant,
  }) async {
    final session = ref.read(fournisseurSession);
    if (session == null) {
      return "Session fermée. Reconnectez-vous.";
    }
    final erreurDApprobation = await _approuver(pinDuGerant);
    if (erreurDApprobation != null) {
      return erreurDApprobation;
    }
    final resultat = await ref.read(fournisseurChangerStatutDUtilisateur).executer(
      boutiqueId: session.boutiqueId,
      approbateurId: session.utilisateurId,
      roleDeLApprobateur: session.role,
      utilisateurId: utilisateur.id,
      estActif: estActif,
    );
    final erreur = resultat.erreurOuNull;
    if (erreur != null) {
      return _messagePourErreur(erreur);
    }
    var verbe = "désactivé";
    if (estActif) {
      verbe = "réactivé";
    }
    state = state.copier(
      effacerMessages: true,
      messageDeSucces: "Compte de ${utilisateur.nom} $verbe",
    );
    await charger();
    return null;
  }

  Future<String?> reinitialiserLeCode({
    required Utilisateur utilisateur,
    required String nouveauPin,
    required String pinDuGerant,
  }) async {
    final session = ref.read(fournisseurSession);
    if (session == null) {
      return "Session fermée. Reconnectez-vous.";
    }
    final erreurDApprobation = await _approuver(pinDuGerant);
    if (erreurDApprobation != null) {
      return erreurDApprobation;
    }
    final resultat = await ref.read(fournisseurReinitialiserPin).executer(
      boutiqueId: session.boutiqueId,
      approbateurId: session.utilisateurId,
      roleDeLApprobateur: session.role,
      utilisateurId: utilisateur.id,
      nouveauPin: nouveauPin,
    );
    final erreur = resultat.erreurOuNull;
    if (erreur != null) {
      return _messagePourErreur(erreur);
    }
    state = state.copier(
      effacerMessages: true,
      messageDeSucces: "Nouveau code défini pour ${utilisateur.nom}",
    );
    return null;
  }

  // changement de son propre code : l'ancien est exige, sans passer par un gerant
  Future<String?> changerMonCode({required String ancienPin, required String nouveauPin}) async {
    final session = ref.read(fournisseurSession);
    if (session == null) {
      return "Session fermée. Reconnectez-vous.";
    }
    final resultat = await ref.read(fournisseurDefinirPin).executer(
      utilisateurId: session.utilisateurId,
      nouveauPin: nouveauPin,
      ancienPin: ancienPin,
    );
    final erreur = resultat.erreurOuNull;
    if (erreur != null) {
      return _messagePourErreur(erreur);
    }
    state = state.copier(effacerMessages: true, messageDeSucces: "Votre code a été changé");
    return null;
  }

  // rend null si le code du gerant connecte est bon, sinon le message a afficher
  Future<String?> _approuver(String pin) async {
    final session = ref.read(fournisseurSession);
    if (session == null) {
      return "Session fermée. Reconnectez-vous.";
    }
    final approbation = await ref.read(fournisseurReauthentifierActionSensible).executer(
      approbateurId: session.utilisateurId,
      pin: pin,
      action: ActionSensible.gererUtilisateurs,
    );
    final erreur = approbation.erreurOuNull;
    if (erreur == null) {
      return null;
    }
    return _messagePourErreur(erreur);
  }

  String _messagePourErreur(ErreurMetier erreur) {
    switch (erreur.code) {
      case "permission_refusee":
      case "approbation_refusee":
        return "Seul un gérant peut gérer les comptes.";
      case "utilisateur_invalide":
        return "Indiquez un nom (120 caractères au plus).";
      case "nom_deja_utilise":
        return "Un compte porte déjà ce nom.";
      case "action_interdite":
        return "Cette action n'est pas permise sur ce compte.";
      case "utilisateur_introuvable":
        return "Ce compte n'existe plus.";
      case "ancien_pin_requis":
        return "Saisissez votre code actuel.";
      default:
        final maintenant = ref.read(fournisseurHorloge).maintenant();
        return MessagesDeConnexion.pourErreur(erreur, maintenant: maintenant);
    }
  }
}

final fournisseurControleurDesUtilisateurs =
    NotifierProvider<ControleurDesUtilisateurs, EtatDesUtilisateurs>(
      ControleurDesUtilisateurs.new,
    );
