import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/authentification/domaine/entites/action_sensible.dart";
import "package:go_mystock/fonctionnalites/authentification/presentation/messages_de_connexion.dart";
import "package:go_mystock/fonctionnalites/synchronisation/presentation/etat_de_synchro_gerant.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";

class ControleurDeSynchro extends Notifier<EtatDeLEcranDeSynchro> {
  @override
  EtatDeLEcranDeSynchro build() {
    return const EtatDeLEcranDeSynchro();
  }

  Future<void> charger() async {
    final session = ref.read(fournisseurSession);
    if (session == null) {
      return;
    }
    try {
      final resultat = await ref.read(fournisseurSuivreLaSynchro).consulter(role: session.role);
      final vue = resultat.valeurOuNull;
      if (vue == null) {
        state = state.copier(
          estEnChargement: false,
          messageDErreur: "La synchronisation n'est pas disponible pour votre rôle.",
        );
        return;
      }
      state = state.copier(vue: vue, estEnChargement: false);
    } on Exception {
      state = state.copier(
        estEnChargement: false,
        messageDErreur: "Impossible de lire la file. Réessayez.",
      );
    }
  }

  void effacerMessages() {
    state = state.copier(effacerMessages: true);
  }

  Future<void> relancer(String operationId) async {
    final session = ref.read(fournisseurSession);
    if (session == null) {
      return;
    }
    final resultat = await ref.read(fournisseurSuivreLaSynchro).relancer(
      role: session.role,
      operationId: operationId,
    );
    if (resultat.erreurOuNull != null) {
      state = state.copier(
        effacerMessages: true,
        messageDErreur: "Cette opération ne peut plus être relancée.",
      );
      await charger();
      return;
    }
    state = state.copier(
      effacerMessages: true,
      messageDeSucces: "Opération remise dans la file, elle repartira à la prochaine synchro",
    );
    await charger();
  }

  // rend null quand tout va bien, sinon le message a afficher dans la feuille
  // le code du gerant est redemande : ecarter est definitif pour l'envoi
  Future<String?> ecarter({
    required String operationId,
    required String motif,
    required String pin,
  }) async {
    final session = ref.read(fournisseurSession);
    if (session == null) {
      return "Session fermée. Reconnectez-vous.";
    }
    final approbation = await ref.read(fournisseurReauthentifierActionSensible).executer(
      approbateurId: session.utilisateurId,
      pin: pin,
      action: ActionSensible.gererSynchronisation,
    );
    final erreurDApprobation = approbation.erreurOuNull;
    if (erreurDApprobation != null) {
      if (erreurDApprobation.code == "approbation_refusee") {
        return "Seul un gérant peut écarter une opération.";
      }
      final maintenant = ref.read(fournisseurHorloge).maintenant();
      return MessagesDeConnexion.pourErreur(erreurDApprobation, maintenant: maintenant);
    }
    final resultat = await ref.read(fournisseurSuivreLaSynchro).ecarter(
      role: session.role,
      operationId: operationId,
      motif: motif,
    );
    final erreur = resultat.erreurOuNull;
    if (erreur != null) {
      return _messagePourCode(erreur.code);
    }
    state = state.copier(
      effacerMessages: true,
      messageDeSucces: "Opération écartée, elle reste consultable dans la liste",
    );
    await charger();
    return null;
  }

  String _messagePourCode(String code) {
    switch (code) {
      case "motif_requis":
        return "Indiquez le motif.";
      case "operation_introuvable":
        return "Cette opération n'existe plus.";
      case "operation_non_bloquee":
        return "Cette opération n'est plus bloquée.";
      case "permission_refusee":
        return "Seul un gérant peut écarter une opération.";
      default:
        return "L'opération n'a pas pu être écartée.";
    }
  }
}

final fournisseurControleurDeSynchro = NotifierProvider<ControleurDeSynchro, EtatDeLEcranDeSynchro>(
  ControleurDeSynchro.new,
);
