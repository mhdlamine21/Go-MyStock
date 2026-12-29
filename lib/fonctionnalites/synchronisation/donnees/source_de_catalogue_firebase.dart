import "package:cloud_functions/cloud_functions.dart";

import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/source_de_catalogue.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/erreurs_de_telechargement.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/lot_de_catalogue.dart";
import "package:go_mystock/noyau/types/resultat.dart";

// appelle la cloud function lireLeCatalogue : le serveur filtre par boutique et par droit
class SourceDeCatalogueFirebase implements SourceDeCatalogue {
  SourceDeCatalogueFirebase(this._fonctions);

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
  Future<Resultat<LotDeCatalogue>> lireDepuis({
    required String? curseur,
    required int limite,
  }) async {
    try {
      final appel = _fonctions.httpsCallable("lireLeCatalogue");
      final reponse = await appel.call<Map<Object?, Object?>>({
        "curseur": curseur,
        "limite": limite,
      });
      return Succes<LotDeCatalogue>(lireLaReponse(reponse.data));
    } on FirebaseFunctionsException catch (erreur) {
      if (erreur.code == "unauthenticated") {
        return const Echec<LotDeCatalogue>(ConnexionExpiree());
      }
      if (_CODES_TEMPORAIRES.contains(erreur.code)) {
        return Echec<LotDeCatalogue>(ServeurInjoignable(erreur.message ?? erreur.code));
      }
      return Echec<LotDeCatalogue>(TelechargementRefuse(erreur.message ?? erreur.code));
    } on Object {
      // champ manquant ou de mauvais type : on n'applique rien
      return const Echec<LotDeCatalogue>(ReponseDeCatalogueInvalide());
    }
  }

  // public pour les tests : transforme le json du serveur en lot, ou echoue
  static LotDeCatalogue lireLaReponse(Map<Object?, Object?> donnees) {
    final produits = (donnees["produits"]! as List<Object?>)
        .map((brut) => ProduitRecu.depuisJson(brut! as Map<Object?, Object?>))
        .toList();
    final declinaisons = (donnees["declinaisons"]! as List<Object?>)
        .map((brut) => DeclinaisonRecue.depuisJson(brut! as Map<Object?, Object?>))
        .toList();
    return LotDeCatalogue(
      produits: produits,
      declinaisons: declinaisons,
      curseur: donnees["curseur"] as String?,
      estComplet: donnees["estComplet"]! as bool,
    );
  }
}
