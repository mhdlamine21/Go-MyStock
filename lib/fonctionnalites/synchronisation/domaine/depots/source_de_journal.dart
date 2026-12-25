import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/page_de_journal.dart";
import "package:go_mystock/noyau/types/resultat.dart";

// seul point de contact avec le reseau pour lire le journal des autres telephones
abstract interface class SourceDeJournal {
  // curseur null : depuis le debut
  Future<Resultat<PageDeJournal>> lire({
    required RessourceDuJournal ressource,
    required String? curseur,
    required int limite,
  });
}
