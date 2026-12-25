import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/lot_de_catalogue.dart";
import "package:go_mystock/noyau/types/resultat.dart";

// seul point de contact avec le reseau pour lire le catalogue
abstract interface class SourceDeCatalogue {
  // curseur null : depuis le debut
  Future<Resultat<LotDeCatalogue>> lireDepuis({required String? curseur, required int limite});
}
