import "package:go_mystock/noyau/types/erreur_metier.dart";

// le fichier entier est inutilisable : pas de colonne nom ou prix, vide, ou trop long
final class FichierDImportInvalide extends ErreurMetier {
  const FichierDImportInvalide(String code, String message) : super(code, message);
}
