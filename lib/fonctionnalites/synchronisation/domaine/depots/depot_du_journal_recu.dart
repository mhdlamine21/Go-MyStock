import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/page_de_journal.dart";

abstract interface class DepotDuJournalRecu {
  Future<String?> curseur(String boutiqueId, RessourceDuJournal ressource);

  // ajoute ce que l'appareil n'a pas encore, puis garde le curseur, en une seule transaction
  // journal immuable : un document deja present n'est jamais modifie
  Future<ResultatDApplicationDuJournal> appliquer({
    required String boutiqueId,
    required RessourceDuJournal ressource,
    required PageDeJournal page,
  });
}

final class ResultatDApplicationDuJournal {
  const ResultatDApplicationDuJournal({required this.nouveaux, required this.illisibles});

  final int nouveaux;
  final int illisibles;
}
