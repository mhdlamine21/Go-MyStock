import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/bilan_de_coordination.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/bilan_de_synchro.dart";
import "package:go_mystock/fonctionnalites/synchronisation/donnees/fournisseur_sauvegarde.dart";
import "package:go_mystock/fonctionnalites/synchronisation/presentation/etat_de_la_synchro_auto.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";

class ControleurDeLaSynchroAuto extends Notifier<EtatDeLaSynchroAuto> {
  @override
  EtatDeLaSynchroAuto build() {
    return const EtatDeLaSynchroAuto();
  }

  Future<bool> _estEnLigne() async {
    try {
      return await ref.read(fournisseurEtatDuReseau).estEnLigne();
    } on Object {
      // en test unitaire sans plugin natif, laisse le coordinateur decider
      return true;
    }
  }

  // les compteurs viennent de la file locale : ils restent vrais meme sans reseau
  Future<void> rafraichirLesCompteurs() async {
    final file = ref.read(fournisseurFileDAttente);
    final enAttente = await file.nombreEnAttente();
    final bloquees = await file.operationsBloquees();
    final enLigne = await _estEnLigne();
    state = state.copier(
      estHorsLigne: !enLigne,
      nombreEnAttente: enAttente,
      nombreBloquees: bloquees.length,
    );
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
    final enLigne = await _estEnLigne();
    if (!enLigne) {
      state = state.copier(
        estHorsLigne: true,
        message: "Pas de connexion : en attente de connexion.",
      );
      return;
    }

    state = state.copier(estEnCours: true, estHorsLigne: false, effacerMessage: true);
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

    String? messageSauvegarde;
    if (!bilan.aBesoinDeReconnexion && bilan.envoi.raisonDArret != RaisonDArret.horsLigne) {
      messageSauvegarde = await _sauvegarderOuRestaurer(
        boutiqueId: session.boutiqueId,
        role: session.role,
        utilisateurId: session.utilisateurId,
      );
    }

    // si le compte actif vient d'etre desactive par le gerant, ferme la session aussitot
    final utilisateurActuel = await ref
        .read(fournisseurDepotDUtilisateurs)
        .trouver(session.utilisateurId);
    if (utilisateurActuel != null && !utilisateurActuel.estActif) {
      ref.read(fournisseurSession.notifier).fermer();
      state = state.copier(
        estEnCours: false,
        message: "Votre compte a été désactivé par le gérant.",
      );
      return;
    }

    await rafraichirLesCompteurs();
    var reussiteLe = state.derniereReussiteLe;
    if (bilan.estReussie && messageSauvegarde == null) {
      reussiteLe = ref.read(fournisseurHorloge).maintenant();
    }
    final message = _messagePour(bilan) ?? messageSauvegarde;
    state = state.copier(
      estEnCours: false,
      estHorsLigne: bilan.envoi.raisonDArret == RaisonDArret.horsLigne,
      derniereReussiteLe: reussiteLe,
      message: message,
      effacerMessage: bilan.estReussie && message == null,
      aBesoinDeReconnexion: bilan.aBesoinDeReconnexion,
    );
  }

  // branche SauvegardeEtRestauration : restaure sur telephone neuf vide, sinon sauvegarde
  Future<String?> _sauvegarderOuRestaurer({
    required String boutiqueId,
    required dynamic role,
    required String utilisateurId,
  }) async {
    final service = ref.read(fournisseurServiceSauvegarde);
    if (service == null) {
      return null;
    }
    final chargeur = ref.read(fournisseurChargeurSauvegardeLocale);
    try {
      final vide = await chargeur.boutiqueEstVide(boutiqueId);
      if (vide) {
        final restauree = await service.restaurer(boutiqueId: boutiqueId, role: role);
        if (restauree.totalDocuments > 0) {
          await chargeur.appliquer(boutiqueId: boutiqueId, role: role, donnees: restauree);
        }
        return null;
      }
      final extrait = await chargeur.extraire(boutiqueId: boutiqueId, role: role);
      await service.sauvegarder(
        boutiqueId: boutiqueId,
        role: role,
        utilisateurId: utilisateurId,
        donnees: extrait,
      );
      return null;
    } on Object {
      return "La sauvegarde complète n'a pas pu se terminer. Nouvel essai plus tard.";
    }
  }

  Future<String?> restaurerDepuisCloud() async {
    final session = ref.read(fournisseurSession);
    if (session == null) {
      return "Connectez-vous d'abord.";
    }
    final service = ref.read(fournisseurServiceSauvegarde);
    if (service == null) {
      return "La sauvegarde en ligne n'est pas activée.";
    }
    final enLigne = await ref.read(fournisseurEtatDuReseau).estEnLigne();
    if (!enLigne) {
      state = state.copier(estHorsLigne: true, message: "En attente de connexion");
      return "En attente de connexion";
    }
    state = state.copier(estEnCours: true, estHorsLigne: false, effacerMessage: true);
    try {
      final restauree = await service.restaurer(
        boutiqueId: session.boutiqueId,
        role: session.role,
      );
      await ref.read(fournisseurChargeurSauvegardeLocale).appliquer(
            boutiqueId: session.boutiqueId,
            role: session.role,
            donnees: restauree,
          );
      state = state.copier(
        estEnCours: false,
        derniereReussiteLe: ref.read(fournisseurHorloge).maintenant(),
        effacerMessage: true,
      );
      return null;
    } on Object {
      state = state.copier(
        estEnCours: false,
        message: "Impossible de restaurer la boutique. Réessayez.",
      );
      return "Impossible de restaurer la boutique. Réessayez.";
    }
  }

  String? _messagePour(BilanDeCoordination bilan) {
    if (bilan.aBesoinDeReconnexion) {
      return "Reconnectez-vous pour synchroniser.";
    }
    switch (bilan.envoi.raisonDArret) {
      case RaisonDArret.horsLigne:
        return "Pas de connexion : en attente de connexion.";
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
