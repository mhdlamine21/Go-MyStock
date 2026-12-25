import "package:go_mystock/noyau/constantes.dart";

// apres 5 echecs de suite : 30 s, puis le delai double a chaque nouvel echec, plafonne a 15 min
abstract final class PolitiqueDeVerrouillage {
  static int essaisRestants(int echecsConsecutifs) {
    final restants = MAX_ECHECS_PIN_AVANT_VERROUILLAGE - echecsConsecutifs;
    if (restants < 0) {
      return 0;
    }
    return restants;
  }

  // null tant que le seuil n'est pas atteint
  static Duration? dureeDeVerrouillage(int echecsConsecutifs) {
    if (echecsConsecutifs < MAX_ECHECS_PIN_AVANT_VERROUILLAGE) {
      return null;
    }
    final doublements = echecsConsecutifs - MAX_ECHECS_PIN_AVANT_VERROUILLAGE;
    var duree = VERROUILLAGE_PIN_INITIAL;
    for (var i = 0; i < doublements; i++) {
      duree = duree * 2;
      if (duree >= VERROUILLAGE_PIN_MAXIMUM) {
        return VERROUILLAGE_PIN_MAXIMUM;
      }
    }
    return duree;
  }
}
