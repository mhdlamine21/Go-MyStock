import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/configuration/presentation/etat_des_parametres.dart";
import "package:go_mystock/fonctionnalites/configuration/presentation/prix_automatique.dart";
import "package:go_mystock/fonctionnalites/synchronisation/presentation/demandes_de_synchro.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/injection/delai_d_inactivite.dart";

class ControleurDesParametres extends Notifier<EtatDesParametres> {
  @override
  EtatDesParametres build() {
    return const EtatDesParametres();
  }

  Future<void> charger() async {
    final session = ref.read(fournisseurSession);
    if (session == null) {
      return;
    }
    try {
      final parametres = await ref.read(fournisseurGererLesParametres).lire(session.boutiqueId);
      if (parametres == null) {
        state = state.copier(
          estEnChargement: false,
          messageDErreur: "Cette boutique est introuvable sur l'appareil.",
        );
        return;
      }
      ref
          .read(fournisseurPrixAutomatique.notifier)
          .definir(parametres.remplirPrixAutomatiquement);
      state = state.copier(parametres: parametres, estEnChargement: false);
    } on Exception {
      state = state.copier(
        estEnChargement: false,
        messageDErreur: "Impossible de lire les paramètres. Réessayez.",
      );
    }
  }

  void effacerMessages() {
    state = state.copier(effacerMessages: true);
  }

  // rend null quand tout va bien, sinon le message a afficher sous le formulaire
  Future<String?> enregistrer({
    required String nomDeBoutique,
    required int delaiEnMinutes,
    bool remplirPrixAutomatiquement = true,
    int plafondCreditParDefaut = 0,
  }) async {
    final session = ref.read(fournisseurSession);
    if (session == null) {
      return "Session fermée. Reconnectez-vous.";
    }
    final resultat = await ref.read(fournisseurGererLesParametres).enregistrer(
      boutiqueId: session.boutiqueId,
      role: session.role,
      nomDeBoutique: nomDeBoutique,
      delaiEnMinutes: delaiEnMinutes,
      remplirPrixAutomatiquement: remplirPrixAutomatiquement,
      plafondCreditParDefaut: plafondCreditParDefaut,
    );
    final erreur = resultat.erreurOuNull;
    if (erreur != null) {
      return _messagePourCode(erreur.code);
    }
    final parametres = resultat.valeurOuNull!;
    // le nouveau delai s'applique tout de suite, sans attendre la prochaine connexion
    ref.read(fournisseurDelaiDInactivite.notifier).definir(parametres.delaiDInactivite);
    ref
        .read(fournisseurPrixAutomatique.notifier)
        .definir(parametres.remplirPrixAutomatiquement);
    ref.read(fournisseurDemandesDeSynchro.notifier).demander();
    state = state.copier(
      parametres: parametres,
      effacerMessages: true,
      messageDeSucces: "Paramètres enregistrés",
    );
    return null;
  }

  String _messagePourCode(String code) {
    switch (code) {
      case "permission_refusee":
        return "Seul un gérant peut changer les paramètres.";
      case "parametres_invalides":
        return "Vérifiez le nom de la boutique et le délai choisi.";
      default:
        return "Les paramètres n'ont pas pu être enregistrés.";
    }
  }
}

final fournisseurControleurDesParametres =
    NotifierProvider<ControleurDesParametres, EtatDesParametres>(ControleurDesParametres.new);
