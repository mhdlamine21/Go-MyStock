abstract final class CalculateurDeCout {
  // cout en francs d'une partie du lot, arrondi au franc le plus proche
  static int coutDe({
    required int quantite,
    required int coutTotal,
    required int quantiteRecue,
  }) {
    if (quantiteRecue <= 0) {
      return 0;
    }
    return (quantite * coutTotal + quantiteRecue ~/ 2) ~/ quantiteRecue;
  }
}
