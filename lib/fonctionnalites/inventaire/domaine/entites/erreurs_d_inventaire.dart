import "package:go_mystock/noyau/types/erreur_metier.dart";

final class InventaireInvalide extends ErreurMetier {
  const InventaireInvalide(String message) : super("inventaire_invalide", message);
}
