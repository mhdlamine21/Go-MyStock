import "package:go_mystock/noyau/types/erreur_metier.dart";

final class ConfigurationInvalide extends ErreurMetier {
  const ConfigurationInvalide(String message) : super("configuration_invalide", message);
}

final class BoutiqueDejaConfiguree extends ErreurMetier {
  const BoutiqueDejaConfiguree()
    : super("boutique_deja_configuree", "cet appareil a deja une boutique");
}

final class ParametresInvalides extends ErreurMetier {
  const ParametresInvalides(String message) : super("parametres_invalides", message);
}
