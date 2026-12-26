abstract final class CalculateurDeCout {
  // cout d'une unite de vente (piece ou kilo), arrondi au franc le plus proche
  static int coutParUniteDeVente({
    required int coutTotal,
    required int quantiteRecue,
    required int diviseur,
  }) {
    if (quantiteRecue <= 0) {
      return 0;
    }
    return (coutTotal * diviseur + quantiteRecue ~/ 2) ~/ quantiteRecue;
  }
}
