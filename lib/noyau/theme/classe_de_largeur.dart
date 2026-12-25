import "package:go_mystock/noyau/theme/jetons_espacements.dart";

// la mise en page suit la largeur disponible, jamais le modele de l'appareil :
// un pliant ouvert, une fenetre redimensionnee ou une rotation donnent le meme resultat
enum ClasseDeLargeur {
  tresCompact,
  compact,
  moyen,
  etendu;

  static const double SEUIL_COMPACT = 360;
  static const double SEUIL_MOYEN = 600;
  static const double SEUIL_ETENDU = 840;

  static ClasseDeLargeur depuisLargeur(double largeur) {
    if (largeur < SEUIL_COMPACT) {
      return ClasseDeLargeur.tresCompact;
    }
    if (largeur < SEUIL_MOYEN) {
      return ClasseDeLargeur.compact;
    }
    if (largeur < SEUIL_ETENDU) {
      return ClasseDeLargeur.moyen;
    }
    return ClasseDeLargeur.etendu;
  }

  // barre basse sur smartphone, rail lateral des 600 dp
  bool get aRailLateral => this == ClasseDeLargeur.moyen || this == ClasseDeLargeur.etendu;

  // sur tres petit ecran les onglets sont des icones seules, etiquette au long appui
  bool get aEtiquettesDeNavigation => this != ClasseDeLargeur.tresCompact;

  bool get aRailEtendu => this == ClasseDeLargeur.etendu;

  double get margeEcran {
    if (this == ClasseDeLargeur.tresCompact) {
      return MARGE_ECRAN_TRES_COMPACT;
    }
    return MARGE_ECRAN;
  }

  // nombre de colonnes de contenu : 1, 1, 2, 3
  int get nombreDeColonnes {
    switch (this) {
      case ClasseDeLargeur.tresCompact:
      case ClasseDeLargeur.compact:
        return 1;
      case ClasseDeLargeur.moyen:
        return 2;
      case ClasseDeLargeur.etendu:
        return 3;
    }
  }
}
