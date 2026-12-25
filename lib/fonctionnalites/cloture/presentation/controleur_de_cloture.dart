import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/cloture/presentation/etat_de_cloture.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/types/montant.dart";

class ControleurDeCloture extends Notifier<EtatDeCloture> {
  @override
  EtatDeCloture build() {
    return const EtatDeCloture();
  }

  Future<void> charger() async {
    final session = ref.read(fournisseurSession);
    if (session == null) {
      return;
    }
    final cas = ref.read(fournisseurCloturerLaCaisse);
    try {
      final resultat = await cas.apercu(boutiqueId: session.boutiqueId, role: session.role);
      final apercu = resultat.valeurOuNull;
      if (apercu == null) {
        state = state.copier(
          estEnChargement: false,
          messageDErreur: "La clôture n'est pas disponible pour votre rôle.",
        );
        return;
      }
      final derniere = await cas.derniereDuJour(boutiqueId: session.boutiqueId);
      state = state.copier(apercu: apercu, derniereCloture: derniere, estEnChargement: false);
    } on Exception {
      state = state.copier(
        estEnChargement: false,
        messageDErreur: "Impossible de lire les ventes du jour. Réessayez.",
      );
    }
  }

  void effacerMessages() {
    state = state.copier(effacerMessages: true);
  }

  // rend null quand tout va bien, sinon le message a afficher sous le formulaire
  Future<String?> cloturer({
    required Montant fondDeCaisse,
    required Montant especesComptees,
    String? note,
  }) async {
    final session = ref.read(fournisseurSession);
    if (session == null) {
      return "Session fermée. Reconnectez-vous.";
    }
    final resultat = await ref.read(fournisseurCloturerLaCaisse).cloturer(
      boutiqueId: session.boutiqueId,
      emplacementId: session.emplacementId,
      utilisateurId: session.utilisateurId,
      role: session.role,
      fondDeCaisse: fondDeCaisse,
      especesComptees: especesComptees,
      note: note,
    );
    final erreur = resultat.erreurOuNull;
    if (erreur != null) {
      if (erreur.code == "permission_refusee") {
        return "Votre rôle ne permet pas de clôturer la caisse.";
      }
      return "Vérifiez les montants saisis.";
    }
    state = state.copier(
      effacerMessages: true,
      messageDeSucces: "Caisse clôturée",
      derniereCloture: resultat.valeurOuNull,
    );
    return null;
  }
}

final fournisseurControleurDeCloture = NotifierProvider<ControleurDeCloture, EtatDeCloture>(
  ControleurDeCloture.new,
);
