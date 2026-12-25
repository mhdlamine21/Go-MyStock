import "package:go_mystock/noyau/types/erreur_metier.dart";

final class UtilisateurInvalide extends ErreurMetier {
  const UtilisateurInvalide(String message) : super("utilisateur_invalide", message);
}

final class NomDejaUtilise extends ErreurMetier {
  const NomDejaUtilise() : super("nom_deja_utilise", "un compte porte deja ce nom");
}

final class ActionInterdite extends ErreurMetier {
  const ActionInterdite(String message) : super("action_interdite", message);
}
