import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/bilan_de_synchro.dart";
import "package:go_mystock/fonctionnalites/tableau_de_bord/presentation/etat_d_accueil.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";

// lit le tableau de bord et l'etat de la file : l'accueil ne calcule rien lui-meme
class ControleurDAccueil extends Notifier<EtatDAccueil> {
  @override
  EtatDAccueil build() {
    return const EtatDAccueil();
  }

  Future<void> charger() async {
    final session = ref.read(fournisseurSession);
    if (session == null) {
      return;
    }
    try {
      final resultat = await ref.read(fournisseurConsulterTableauDeBord).executer(
        boutiqueId: session.boutiqueId,
        role: session.role,
      );
      final erreur = resultat.erreurOuNull;
      if (erreur != null) {
        state = EtatDAccueil(
          estEnChargement: false,
          messageDErreur: "Le tableau de bord n'est pas disponible pour votre rôle.",
        );
        return;
      }
      final file = ref.read(fournisseurFileDAttente);
      final enAttente = await file.nombreEnAttente();
      final bloquees = await file.operationsBloquees();
      final estEnLigne = await ref.read(fournisseurEtatDuReseau).estEnLigne();
      state = EtatDAccueil(
        tableau: resultat.valeurOuNull,
        etatDeSynchro: EtatDeSynchro(nombreEnAttente: enAttente, nombreBloquees: bloquees.length),
        estEnLigne: estEnLigne,
        estEnChargement: false,
      );
    } on Exception {
      state = const EtatDAccueil(
        estEnChargement: false,
        messageDErreur: "Impossible de lire les données. Réessayez.",
      );
    }
  }
}

final fournisseurControleurDAccueil = NotifierProvider<ControleurDAccueil, EtatDAccueil>(
  ControleurDAccueil.new,
);
