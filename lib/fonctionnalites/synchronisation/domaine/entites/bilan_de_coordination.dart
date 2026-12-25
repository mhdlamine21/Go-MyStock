import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/bilan_de_synchro.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/lot_de_catalogue.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/page_de_journal.dart";
import "package:go_mystock/noyau/types/erreur_metier.dart";

// ce qui s'est passe pendant une passe : l'envoi, puis le telechargement s'il a eu lieu
@immutable
final class BilanDeCoordination {
  const BilanDeCoordination({
    required this.envoi,
    this.telechargement,
    this.erreurDeTelechargement,
    this.journal,
    this.erreurDeJournal,
    this.estIgnoree = false,
  });

  // une passe ignoree : une autre tournait deja, ou la derniere est trop recente
  const BilanDeCoordination.ignoree()
    : envoi = const BilanDeSynchro(
        envoyees: 0,
        refusees: 0,
        raisonDArret: RaisonDArret.dejaEnCours,
      ),
      telechargement = null,
      erreurDeTelechargement = null,
      journal = null,
      erreurDeJournal = null,
      estIgnoree = true;

  final BilanDeSynchro envoi;
  final BilanDeTelechargement? telechargement;
  final ErreurMetier? erreurDeTelechargement;
  final BilanDuJournal? journal;
  final ErreurMetier? erreurDeJournal;
  final bool estIgnoree;

  // vrai quand tout est parti et tout est arrive
  bool get estReussie {
    if (estIgnoree || !envoi.estComplete) {
      return false;
    }
    if (erreurDeTelechargement != null || erreurDeJournal != null) {
      return false;
    }
    return telechargement != null && journal != null;
  }

  bool get aBesoinDeReconnexion {
    return envoi.raisonDArret == RaisonDArret.sessionExpiree ||
        erreurDeTelechargement?.code == "session_expiree" ||
        erreurDeJournal?.code == "session_expiree";
  }
}
