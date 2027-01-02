import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/rapports/domaine/entites/periode_de_rapport.dart";
import "package:go_mystock/fonctionnalites/rapports/presentation/etat_de_rapports.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";

class ControleurDeRapports extends Notifier<EtatDeRapports> {
  @override
  EtatDeRapports build() {
    return const EtatDeRapports();
  }

  Future<void> charger() async {
    final session = ref.read(fournisseurSession);
    if (session == null) {
      return;
    }
    final periode = state.periode;
    try {
      final resultat = await ref.read(fournisseurConsulterRapports).executer(
        boutiqueId: session.boutiqueId,
        role: session.role,
        periode: periode,
        utilisateurId: session.utilisateurId,
      );
      // un autre bouton de periode a pu etre touche pendant la lecture
      if (state.periode != periode) {
        return;
      }
      final erreur = resultat.erreurOuNull;
      if (erreur != null) {
        state = state.copier(
          estEnChargement: false,
          messageDErreur: "Les rapports ne sont pas disponibles pour votre rôle.",
        );
        return;
      }
      state = state.copier(
        rapport: resultat.valeurOuNull,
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

final fournisseurControleurDeRapports = NotifierProvider<ControleurDeRapports, EtatDeRapports>(
  ControleurDeRapports.new,
);
