// genere depuis conception_visuelle/jetons/jetons_design.json : changer le json, pas ce fichier
import "package:flutter/material.dart";

// couleurs semantiques de Go MyStock, theme clair et theme sombre
@immutable
class JetonsCouleurs extends ThemeExtension<JetonsCouleurs> {
  const JetonsCouleurs({
    required this.fond,
    required this.surface,
    required this.surface2,
    required this.surface3,
    required this.bordure,
    required this.bordureChamp,
    required this.texte,
    required this.texteDoux,
    required this.texteInverse,
    required this.primaire,
    required this.surPrimaire,
    required this.primaireDoux,
    required this.primaireTexte,
    required this.succes,
    required this.succesDoux,
    required this.avertissement,
    required this.avertissementDoux,
    required this.erreur,
    required this.erreurDoux,
    required this.info,
    required this.infoDoux,
    required this.horsLigne,
    required this.superposition,
  });

  final Color fond;
  final Color surface;
  final Color surface2;
  final Color surface3;
  final Color bordure;
  final Color bordureChamp;
  final Color texte;
  final Color texteDoux;
  final Color texteInverse;
  final Color primaire;
  final Color surPrimaire;
  final Color primaireDoux;
  final Color primaireTexte;
  final Color succes;
  final Color succesDoux;
  final Color avertissement;
  final Color avertissementDoux;
  final Color erreur;
  final Color erreurDoux;
  final Color info;
  final Color infoDoux;
  final Color horsLigne;
  final Color superposition;

  static const JetonsCouleurs clair = JetonsCouleurs(
    fond: Color(0xFFFAF7F4),
    surface: Color(0xFFFFFFFF),
    surface2: Color(0xFFF3EEE9),
    surface3: Color(0xFFEBE4DD),
    bordure: Color(0xFFE8E0D8),
    bordureChamp: Color(0xFF8A7F75),
    texte: Color(0xFF1E1A17),
    texteDoux: Color(0xFF5F564F),
    texteInverse: Color(0xFFFFFFFF),
    primaire: Color(0xFFF26B1D),
    surPrimaire: Color(0xFF1E1A17),
    primaireDoux: Color(0xFFFFE9D6),
    primaireTexte: Color(0xFFB3420A),
    succes: Color(0xFF1B7A4B),
    succesDoux: Color(0xFFE3F6EC),
    avertissement: Color(0xFF9A5200),
    avertissementDoux: Color(0xFFFFF3C9),
    erreur: Color(0xFFC42B2B),
    erreurDoux: Color(0xFFFFE0E3),
    info: Color(0xFF1D5FD1),
    infoDoux: Color(0xFFE6F0FF),
    horsLigne: Color(0xFF5F564F),
    superposition: Color(0x991E1A17),
  );

  static const JetonsCouleurs sombre = JetonsCouleurs(
    fond: Color(0xFF14110F),
    surface: Color(0xFF1E1A17),
    surface2: Color(0xFF27211D),
    surface3: Color(0xFF312A25),
    bordure: Color(0xFF332C27),
    bordureChamp: Color(0xFF857A70),
    texte: Color(0xFFF2ECE6),
    texteDoux: Color(0xFFB3A99F),
    texteInverse: Color(0xFF14110F),
    primaire: Color(0xFFFF8A45),
    surPrimaire: Color(0xFF1E1A17),
    primaireDoux: Color(0xFF3A2A1E),
    primaireTexte: Color(0xFFFF9A5C),
    succes: Color(0xFF4CCB96),
    succesDoux: Color(0xFF1B3328),
    avertissement: Color(0xFFF2B04C),
    avertissementDoux: Color(0xFF3A331A),
    erreur: Color(0xFFFF8A8F),
    erreurDoux: Color(0xFF41222A),
    info: Color(0xFF7BA6FF),
    infoDoux: Color(0xFF1E2B45),
    horsLigne: Color(0xFFB3A99F),
    superposition: Color(0xB3000000),
  );

  // les deux themes sont concus separement : pas d'interpolation, on bascule d'un jeu a l'autre
  @override
  JetonsCouleurs copyWith() => this;

  @override
  JetonsCouleurs lerp(ThemeExtension<JetonsCouleurs>? autre, double t) {
    if (autre is! JetonsCouleurs) {
      return this;
    }
    if (t < 0.5) {
      return this;
    }
    return autre;
  }
}

extension JetonsCouleursContexte on BuildContext {
  JetonsCouleurs get jetons => Theme.of(this).extension<JetonsCouleurs>()!;
}
