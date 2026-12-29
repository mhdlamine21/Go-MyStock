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
    if (erreur is EmailInvalide) {
      return "L'adresse e-mail n'est pas valide.";
    }
    if (erreur is MotDePasseTropFaible) {
      return "Le mot de passe doit contenir au moins 6 caractères.";
    }
    if (erreur is EmailDejaUtilise) {
      return "Un compte existe déjà avec cette adresse e-mail.";
    }
    if (erreur is IdentifiantsCloudIncorrects) {
      return "Adresse e-mail ou mot de passe incorrect.";
    }
    if (erreur is CompteCloudDesactive) {
      return "Ce compte a été désactivé par le gérant.";
    }
    if (erreur is CompteCloudIntrouvable) {
      return "Aucune boutique n'est associée à ce compte.";
    }
    if (erreur is ReseauAuthIndisponible) {
      return "Vérifiez votre connexion internet et réessayez.";
    }
    if (erreur is TropDeTentativesCloud) {
      return "Trop de tentatives. Patientez quelques minutes.";
    }
    if (erreur is AuthentificationCloudDesactivee) {
      return "La connexion en ligne n'est pas activée sur cette version.";
    }
    if (erreur is ErreurAuthentificationCloud) {
      return erreur.message;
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
