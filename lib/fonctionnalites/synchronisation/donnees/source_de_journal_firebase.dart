import "package:cloud_functions/cloud_functions.dart";

import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/source_de_journal.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/erreurs_de_telechargement.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/page_de_journal.dart";
import "package:go_mystock/noyau/types/resultat.dart";

// appelle la cloud function lireLeJournal : le serveur filtre par boutique et par droit
class SourceDeJournalFirebase implements SourceDeJournal {
  SourceDeJournalFirebase(this._fonctions);

  final FirebaseFunctions _fonctions;

  static const Set<String> _CODES_TEMPORAIRES = {
    "unavailable",
    "deadline-exceeded",
    "internal",
    "resource-exhausted",
    "aborted",
    "cancelled",
    "unknown",
  };

  @override
  Future<Resultat<PageDeJournal>> lire({
    required RessourceDuJournal ressource,
    required String? curseur,
    required int limite,
  }) async {
    try {
      final appel = _fonctions.httpsCallable("lireLeJournal");
      final reponse = await appel.call<Map<Object?, Object?>>({
        "ressource": ressource.nomServeur,
        "curseur": curseur,
        "limite": limite,
      });
      return Succes<PageDeJournal>(lireLaReponse(reponse.data));
    } on FirebaseFunctionsException catch (erreur) {
      if (erreur.code == "unauthenticated") {
        return const Echec<PageDeJournal>(ConnexionExpiree());
      }
      if (_CODES_TEMPORAIRES.contains(erreur.code)) {
        return Echec<PageDeJournal>(ServeurInjoignable(erreur.message ?? erreur.code));
      }
      return Echec<PageDeJournal>(TelechargementRefuse(erreur.message ?? erreur.code));
    } on Object {
      // champ manquant ou de mauvais type : on n'applique rien
      return const Echec<PageDeJournal>(ReponseDeCatalogueInvalide());
    }
  }

  // public pour les tests : transforme le json du serveur en page, ou echoue
  static PageDeJournal lireLaReponse(Map<Object?, Object?> donnees) {
    final documents = (donnees["documents"]! as List<Object?>)
        .map((brut) => brut! as Map<Object?, Object?>)
        .toList();
    return PageDeJournal(
      documents: documents,
      curseur: donnees["curseur"] as String?,
      estComplet: donnees["estComplet"]! as bool,
    );
  }
}
