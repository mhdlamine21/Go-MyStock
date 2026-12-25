import "dart:ui";

import "package:flutter/painting.dart";

// styles du design system : taille, interligne, graisse. Inter est embarquee, rien a telecharger
abstract final class JetonsTypographie {
  static const String FAMILLE = "Inter";

  // chiffres de meme largeur : les montants s'alignent en colonnes
  static const List<FontFeature> CHIFFRES_TABULAIRES = [FontFeature.tabularFigures()];

  static TextStyle _style(double taille, double interligne, FontWeight graisse) {
    return TextStyle(
      fontFamily: FAMILLE,
      fontSize: taille,
      height: interligne / taille,
      fontWeight: graisse,
      fontFeatures: CHIFFRES_TABULAIRES,
    );
  }

  static final TextStyle affichage = _style(32, 40, FontWeight.w700);
  static final TextStyle titre1 = _style(24, 32, FontWeight.w700);
  static final TextStyle titre2 = _style(20, 28, FontWeight.w600);
  static final TextStyle titre3 = _style(16, 24, FontWeight.w600);
  static final TextStyle corps = _style(16, 24, FontWeight.w400);
  static final TextStyle corpsPetit = _style(14, 20, FontWeight.w400);

  // 12 dp est le minimum absolu, jamais en dessous
  static final TextStyle legende = _style(12, 16, FontWeight.w500);
  static final TextStyle chiffreKpi = _style(28, 32, FontWeight.w700);
  static final TextStyle bouton = _style(16, 24, FontWeight.w600);
}
