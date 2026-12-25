import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/rapports/domaine/entites/periode_de_rapport.dart";
import "package:go_mystock/fonctionnalites/rapports/presentation/etat_de_l_historique_des_pertes.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";

class ControleurDeLHistoriqueDesPertes extends Notifier<EtatDeLHistoriqueDesPertes> {
  @override
  EtatDeLHistoriqueDesPertes build() {
    return const EtatDeLHistoriqueDesPertes();
  }

  Future<void> charger() async {
    final session = ref.read(fournisseurSession);
    if (session == null) {
      return;
    }
    final periode = state.periode;
    try {
      final resultat = await ref.read(fournisseurConsulterHistoriqueDesPertes).executer(
        boutiqueId: session.boutiqueId,
        role: session.role,
        periode: periode,
      );
      // un autre bouton de periode a pu etre touche pendant la lecture
      if (state.periode != periode) {
        return;
      }
      final declarations = resultat.valeurOuNull;
      if (declarations == null) {
        state = state.copier(
          estEnChargement: false,
          messageDErreur: "L'historique des pertes n'est pas disponible pour votre rôle.",
        );
        return;
      }
      state = state.copier(
        declarations: declarations,
        estEnChargement: false,
        effacerErreur: true,
      );
    } on Exception {
      state = state.copier(
        estEnChargement: false,
        messageDErreur: "Impossible de lire les données. Réessayez.",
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

final fournisseurControleurDeLHistoriqueDesPertes =
    NotifierProvider<ControleurDeLHistoriqueDesPertes, EtatDeLHistoriqueDesPertes>(
      ControleurDeLHistoriqueDesPertes.new,
    );
