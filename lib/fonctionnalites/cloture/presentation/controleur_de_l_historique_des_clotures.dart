import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/cloture/presentation/etat_de_l_historique_des_clotures.dart";
import "package:go_mystock/fonctionnalites/rapports/domaine/entites/periode_de_rapport.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";

class ControleurDeLHistoriqueDesClotures extends Notifier<EtatDeLHistoriqueDesClotures> {
  @override
  EtatDeLHistoriqueDesClotures build() {
    return const EtatDeLHistoriqueDesClotures();
  }

  Future<void> charger() async {
    final session = ref.read(fournisseurSession);
    if (session == null) {
      return;
    }
    final periode = state.periode;
    try {
      final resultat = await ref.read(fournisseurConsulterLesClotures).executer(
        boutiqueId: session.boutiqueId,
        role: session.role,
        periode: periode,
      );
      // un autre bouton de periode a pu etre touche pendant la lecture
      if (state.periode != periode) {
        return;
      }
      final historique = resultat.valeurOuNull;
      if (historique == null) {
        state = state.copier(
          estEnChargement: false,
          messageDErreur: "L'historique des clôtures est réservé au gérant.",
        );
        return;
      }
      state = state.copier(historique: historique, estEnChargement: false, effacerErreur: true);
    } on Exception {
      state = state.copier(
        estEnChargement: false,
        messageDErreur: "Impossible de lire les clôtures. Réessayez.",
      );
    }
  }

  Future<void> choisirLaPeriode(PeriodeDeRapport periode) async {
    if (periode == state.periode) {
      return;
    }
    state = state.copier(periode: periode, estEnChargement: true);
    await charger();
  }
}

final fournisseurControleurDeLHistoriqueDesClotures =
    NotifierProvider<ControleurDeLHistoriqueDesClotures, EtatDeLHistoriqueDesClotures>(
      ControleurDeLHistoriqueDesClotures.new,
    );
