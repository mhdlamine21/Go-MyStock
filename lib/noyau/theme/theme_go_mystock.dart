import "package:flutter/material.dart";

import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";

// deux themes concus separement, pas une inversion automatique : ni noir pur, ni blanc pur
abstract final class ThemeGoMyStock {
  static ThemeData get clair => _construire(JetonsCouleurs.clair, Brightness.light);

  static ThemeData get sombre => _construire(JetonsCouleurs.sombre, Brightness.dark);

  static ThemeData _construire(JetonsCouleurs jetons, Brightness luminosite) {
    final schema = ColorScheme(
      brightness: luminosite,
      primary: jetons.primaire,
      // du texte fonce sur l'orange : 5,67:1, le blanc n'atteindrait pas 4,5:1
      onPrimary: jetons.surPrimaire,
      primaryContainer: jetons.primaireDoux,
      onPrimaryContainer: jetons.primaireTexte,
      secondary: jetons.primaireTexte,
      onSecondary: jetons.texteInverse,
      error: jetons.erreur,
      onError: jetons.texteInverse,
      errorContainer: jetons.erreurDoux,
      onErrorContainer: jetons.erreur,
      surface: jetons.surface,
      onSurface: jetons.texte,
      onSurfaceVariant: jetons.texteDoux,
      outline: jetons.bordureChamp,
      outlineVariant: jetons.bordure,
      surfaceContainerLowest: jetons.fond,
      surfaceContainerLow: jetons.surface,
      surfaceContainer: jetons.surface2,
      surfaceContainerHigh: jetons.surface3,
      surfaceContainerHighest: jetons.surface3,
      scrim: jetons.superposition,
    );

    final textes = TextTheme(
      displaySmall: JetonsTypographie.affichage,
      headlineMedium: JetonsTypographie.titre1,
      titleLarge: JetonsTypographie.titre2,
      titleMedium: JetonsTypographie.titre3,
      bodyLarge: JetonsTypographie.corps,
      bodyMedium: JetonsTypographie.corpsPetit,
      bodySmall: JetonsTypographie.legende,
      labelLarge: JetonsTypographie.bouton,
      labelMedium: JetonsTypographie.legende,
    ).apply(bodyColor: jetons.texte, displayColor: jetons.texte);

    final formeChamp = RoundedRectangleBorder(borderRadius: BorderRadius.circular(RAYON_CHAMP));

    return ThemeData(
      useMaterial3: true,
      brightness: luminosite,
      colorScheme: schema,
      scaffoldBackgroundColor: jetons.fond,
      canvasColor: jetons.fond,
      fontFamily: JetonsTypographie.FAMILLE,
      textTheme: textes,
      extensions: <ThemeExtension<dynamic>>[jetons],
      // clair : ombre douce. sombre : on change de niveau de surface, pas d'ombre portee
      cardTheme: CardThemeData(
        color: jetons.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(RAYON_CARTE),
          side: BorderSide(color: jetons.bordure),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(CIBLE_MINIMUM, HAUTEUR_BOUTON),
          shape: formeChamp,
          textStyle: JetonsTypographie.bouton,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(CIBLE_MINIMUM, HAUTEUR_BOUTON),
          shape: formeChamp,
          side: BorderSide(color: jetons.bordureChamp),
          textStyle: JetonsTypographie.bouton,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(CIBLE_MINIMUM, CIBLE_MINIMUM),
          foregroundColor: jetons.primaireTexte,
          textStyle: JetonsTypographie.bouton,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: jetons.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: ESPACE_16, vertical: ESPACE_16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(RAYON_CHAMP),
          borderSide: BorderSide(color: jetons.bordureChamp),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(RAYON_CHAMP),
          borderSide: BorderSide(color: jetons.bordureChamp),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(RAYON_CHAMP),
          borderSide: BorderSide(color: jetons.primaireTexte, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(RAYON_CHAMP),
          borderSide: BorderSide(color: jetons.erreur),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(RAYON_CHAMP),
          borderSide: BorderSide(color: jetons.erreur, width: 2),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: HAUTEUR_BARRE_NAVIGATION,
        backgroundColor: jetons.surface,
        indicatorColor: jetons.primaireDoux,
        labelTextStyle: WidgetStatePropertyAll(
          JetonsTypographie.legende.copyWith(color: jetons.texte),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: jetons.surface,
        indicatorColor: jetons.primaireDoux,
        minWidth: LARGEUR_RAIL,
      ),
      dividerTheme: DividerThemeData(color: jetons.bordure, space: 1, thickness: 1),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: jetons.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(RAYON_FEUILLE)),
        ),
      ),
      // le focus clavier et lecteur d'ecran reste visible
      focusColor: jetons.primaireTexte.withValues(alpha: 0.16),
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
    );
  }
}
