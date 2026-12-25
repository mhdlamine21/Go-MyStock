import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/operation_en_attente.dart";
import "package:go_mystock/noyau/constantes.dart";

// apres trois echecs une operation est bloquee et visible du gerant
abstract final class PolitiqueDeReessai {
  static const Duration _DELAI_PREMIER_ECHEC = Duration(seconds: 30);
  static const Duration _DELAI_SECOND_ECHEC = Duration(minutes: 2);
  static const Duration _DELAI_ECHECS_SUIVANTS = Duration(minutes: 10);

  static Duration delaiApres(int tentatives) {
    if (tentatives <= 1) {
      return _DELAI_PREMIER_ECHEC;
    }
    if (tentatives == 2) {
      return _DELAI_SECOND_ECHEC;
    }
    return _DELAI_ECHECS_SUIVANTS;
  }

  static StatutOperation statutApresEchec(int tentatives) {
    if (tentatives >= MAX_TENTATIVES_SYNCHRO) {
      return StatutOperation.bloquee;
    }
    return StatutOperation.enAttente;
  }
}
