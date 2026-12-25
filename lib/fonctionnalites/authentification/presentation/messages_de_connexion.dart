import "dart:math";

import "package:go_mystock/fonctionnalites/authentification/domaine/entites/erreurs_d_authentification.dart";
import "package:go_mystock/fonctionnalites/configuration/domaine/entites/erreurs_de_configuration.dart";
import "package:go_mystock/noyau/types/erreur_metier.dart";

// les messages du domaine sont techniques : l'ecran affiche des phrases pour le commercant
abstract final class MessagesDeConnexion {
  static String dureeRestante(Duration duree) {
    if (duree.inSeconds < 60) {
      final secondes = max(1, duree.inSeconds);
      return "$secondes s";
    }
    final minutes = (duree.inSeconds / 60).ceil();
    return "$minutes min";
  }

  static String pourErreur(ErreurMetier erreur, {required DateTime maintenant}) {
    if (erreur is PinIncorrect) {
      return _messagePinIncorrect(erreur.essaisRestants);
    }
    if (erreur is CompteVerrouille) {
      final reste = erreur.deverrouilleLe.difference(maintenant);
      return "Trop d'essais. Réessayez dans ${dureeRestante(reste)}.";
    }
    if (erreur is UtilisateurInactif) {
      return "Ce compte est désactivé. Voyez le gérant.";
    }
    if (erreur is CredentielAbsent) {
      return "Aucun code n'est défini pour ce compte. Voyez le gérant.";
    }
    if (erreur is PinInvalide) {
      return "Le code doit contenir entre 4 et 6 chiffres.";
    }
    if (erreur is PinTropFaible) {
      return "Ce code est trop simple. Évitez 0000, 1234 ou 1111.";
    }
    if (erreur is ConfigurationInvalide) {
      return "Renseignez le nom de la boutique et votre nom.";
    }
    if (erreur is BoutiqueDejaConfiguree) {
      return "Cet appareil a déjà une boutique.";
    }
    return "Connexion impossible. Réessayez.";
  }

  static String _messagePinIncorrect(int essaisRestants) {
    if (essaisRestants <= 1) {
      return "Code incorrect. Dernier essai avant verrouillage.";
    }
    return "Code incorrect. Encore $essaisRestants essais.";
  }
}
