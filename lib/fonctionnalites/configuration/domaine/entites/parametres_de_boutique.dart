import "package:meta/meta.dart";

import "package:go_mystock/noyau/constantes.dart";

@immutable
final class ParametresDeBoutique {
  const ParametresDeBoutique({required this.nomDeBoutique, required this.delaiDInactivite});

  final String nomDeBoutique;
  final Duration delaiDInactivite;

  int get delaiEnMinutes => delaiDInactivite.inMinutes;

  // le delai doit etre l'un des choix proposes : un delai libre pourrait verrouiller en continu
  static bool estDelaiAutorise(int minutes) {
    return DELAIS_DE_VERROUILLAGE_PROPOSES_EN_MINUTES.contains(minutes);
  }
}
