import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/bilan_de_coordination.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/bilan_de_synchro.dart";
import "package:go_mystock/fonctionnalites/synchronisation/presentation/etat_de_la_synchro_auto.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";

class ControleurDeLaSynchroAuto extends Notifier<EtatDeLaSynchroAuto> {
  @override
  EtatDeLaSynchroAuto build() {
    return const EtatDeLaSynchroAuto();
  }

  // les compteurs viennent de la file locale : ils restent vrais meme sans reseau
  Future<void> rafraichirLesCompteurs() async {
    final file = ref.read(fournisseurFileDAttente);
    final enAttente = await file.nombreEnAttente();
    final bloquees = await file.operationsBloquees();
    state = state.copier(nombreEnAttente: enAttente, nombreBloquees: bloquees.length);
  }

  Future<void> declencher({bool estManuel = false}) async {
    final session = ref.read(fournisseurSession);
    if (session == null || state.estEnCours) {
      return;
    }
    await rafraichirLesCompteurs();
    if (!ref.read(fournisseurSynchroActivee)) {
      if (estManuel) {
        state = state.copier(
          message: "La synchronisation n'est pas encore activée sur cet appareil.",
        );
      }
      return;
    }
    state = state.copier(estEnCours: true, effacerMessage: true);
    BilanDeCoordination bilan;
    try {
      bilan = await ref.read(fournisseurCoordinateurDeSynchro).synchroniser(
        boutiqueId: session.boutiqueId,
        role: session.role,
        estManuel: estManuel,
      );
    } on Exception {
      state = state.copier(
        estEnCours: false,
        message: "La synchronisation a échoué. Vos données restent sur le téléphone.",
      );
      return;
    }
    if (bilan.estIgnoree) {
      state = state.copier(estEnCours: false);
      return;
    }
    await rafraichirLesCompteurs();
    var reussiteLe = state.derniereReussiteLe;
    if (bilan.estReussie) {
      reussiteLe = ref.read(fournisseurHorloge).maintenant();
    }
    final message = _messagePour(bilan);
    state = state.copier(
      estEnCours: false,
      derniereReussiteLe: reussiteLe,
      message: message,
      effacerMessage: bilan.estReussie && message == null,
      aBesoinDeReconnexion: bilan.aBesoinDeReconnexion,
    );
  }

  String? _messagePour(BilanDeCoordination bilan) {
    if (bilan.aBesoinDeReconnexion) {
      return "Reconnectez-vous pour synchroniser.";
    }
    switch (bilan.envoi.raisonDArret) {
      case RaisonDArret.horsLigne:
        return "Pas de connexion : vos données restent sur le téléphone.";
      case RaisonDArret.serveurIndisponible:
        return "Serveur indisponible, nouvel essai plus tard.";
      case RaisonDArret.terminee:
      case RaisonDArret.sessionExpiree:
      case RaisonDArret.dejaEnCours:
        break;
    }
    if (bilan.envoi.refusees > 0) {
      return "${bilan.envoi.refusees} opération(s) refusée(s) par le serveur : voyez le gérant.";
    }
    if (bilan.erreurDeTelechargement != null) {
      return "Le catalogue n'a pas pu être mis à jour.";
    }
    if (bilan.erreurDeJournal != null) {
      return "Les ventes et le stock des autres téléphones n'ont pas pu être mis à jour.";
    }
    return null;
  }
}

final fournisseurControleurDeLaSynchroAuto =
    NotifierProvider<ControleurDeLaSynchroAuto, EtatDeLaSynchroAuto>(
      ControleurDeLaSynchroAuto.new,
    );
