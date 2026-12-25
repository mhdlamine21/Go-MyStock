import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/identite_serveur.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/passerelle_d_identite.dart";
import "package:go_mystock/fonctionnalites/synchronisation/presentation/etat_des_appareils.dart";
import "package:go_mystock/fonctionnalites/synchronisation/presentation/messages_d_identite.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/securite/role.dart";

class ControleurDesAppareils extends AutoDisposeNotifier<EtatDesAppareils> {
  @override
  EtatDesAppareils build() {
    return const EtatDesAppareils();
  }

  Future<void> charger() async {
    if (!ref.read(fournisseurIdentiteServeur).estConnecte) {
      state = state.copier(estEnChargement: false);
      return;
    }
    try {
      final appareils = await ref.read(fournisseurGererLesAppareils).lister();
      state = state.copier(
        appareils: appareils,
        estEnChargement: false,
        effacerErreur: true,
      );
    } on RefusDIdentite catch (refus) {
      state = state.copier(
        estEnChargement: false,
        messageDErreur: MessagesDIdentite.pourRefus(refus),
      );
    }
  }

  // rend null quand tout va bien, sinon le message a afficher sous le formulaire
  Future<String?> connecter({
    required String courriel,
    required String motDePasse,
    required bool estNouveauCompte,
  }) async {
    final session = ref.read(fournisseurSession);
    if (session == null) {
      return "Session fermée. Reconnectez-vous.";
    }
    final parametres = await ref.read(fournisseurGererLesParametres).lire(session.boutiqueId);
    try {
      await ref.read(fournisseurEnrolerLAppareil).ouvrirLaBoutique(
        courriel: courriel.trim(),
        motDePasse: motDePasse,
        estNouveauCompte: estNouveauCompte,
        boutiqueId: session.boutiqueId,
        emplacementId: session.emplacementId,
        nomDeBoutique: parametres?.nomDeBoutique ?? "",
        nomAppareil: "Appareil de ${session.nomAffiche}",
        utilisateurId: session.utilisateurId,
        nomUtilisateur: session.nomAffiche,
      );
    } on IdentiteIndisponible catch (erreur) {
      return MessagesDIdentite.pourConnexion(erreur);
    } on RefusDIdentite catch (refus) {
      return MessagesDIdentite.pourRefus(refus);
    }
    await charger();
    return null;
  }

  Future<void> inviter(Role role) async {
    try {
      final invitation = await ref.read(fournisseurGererLesAppareils).inviter(role);
      state = state.copier(invitation: invitation, effacerErreur: true);
    } on RefusDIdentite catch (refus) {
      state = state.copier(messageDErreur: MessagesDIdentite.pourRefus(refus));
    }
  }

  void fermerLInvitation() {
    state = state.copier(effacerInvitation: true);
  }

  Future<void> revoquer(String appareilId) async {
    try {
      await ref.read(fournisseurGererLesAppareils).revoquer(appareilId);
    } on RefusDIdentite catch (refus) {
      state = state.copier(messageDErreur: MessagesDIdentite.pourRefus(refus));
      return;
    }
    await charger();
  }
}

final fournisseurControleurDesAppareils =
    NotifierProvider.autoDispose<ControleurDesAppareils, EtatDesAppareils>(
      ControleurDesAppareils.new,
    );
