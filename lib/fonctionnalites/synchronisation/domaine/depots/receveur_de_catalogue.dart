import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/lot_de_catalogue.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/types/resultat.dart";

// recupere le catalogue du serveur : le cas d'usage le realise, les tests le remplacent
abstract interface class ReceveurDeCatalogue {
  Future<Resultat<BilanDeTelechargement>> executer({
    required String boutiqueId,
    required Role role,
  });
}
