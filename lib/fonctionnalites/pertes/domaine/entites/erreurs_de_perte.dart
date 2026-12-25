import "package:go_mystock/noyau/types/erreur_metier.dart";

final class PerteInvalide extends ErreurMetier {
  const PerteInvalide(String message) : super("perte_invalide", message);
}
