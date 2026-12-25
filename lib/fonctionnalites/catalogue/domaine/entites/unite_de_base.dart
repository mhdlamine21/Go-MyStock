// le stock est toujours compte dans l'unite de base : pieces, ou grammes pour le poids
enum UniteDeBase {
  piece,
  gramme;

  // nombre d'unites de base dans l'unite d'affichage et de prix
  int get diviseurDePrix {
    switch (this) {
      case UniteDeBase.piece:
        return 1;
      case UniteDeBase.gramme:
        return 1000;
    }
  }
}
