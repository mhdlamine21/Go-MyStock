import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/bilan_de_synchro.dart";

// envoie la file des operations locales : le moteur la realise, les tests la remplacent
abstract interface class ExpediteurDeFile {
  Future<BilanDeSynchro> synchroniser();
}
