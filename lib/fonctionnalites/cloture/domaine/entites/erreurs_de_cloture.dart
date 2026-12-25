import "package:go_mystock/noyau/types/erreur_metier.dart";

final class ClotureInvalide extends ErreurMetier {
  const ClotureInvalide(String message) : super("cloture_invalide", message);
}
