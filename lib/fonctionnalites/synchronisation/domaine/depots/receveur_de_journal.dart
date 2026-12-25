import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/page_de_journal.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/types/resultat.dart";

// recupere le journal du serveur : le cas d'usage le realise, les tests le remplacent
abstract interface class ReceveurDeJournal {
  Future<Resultat<BilanDuJournal>> executer({required String boutiqueId, required Role role});
}
