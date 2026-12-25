import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/identite_serveur.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/passerelle_d_identite.dart";

// traduit les refus du serveur et de firebase en phrases que le gerant comprend
abstract final class MessagesDIdentite {
  static String pourRefus(RefusDIdentite refus) {
    switch (refus.code) {
      case "already-exists":
        return "Cet identifiant de boutique ou ce compte est déjà utilisé.";
      case "permission-denied":
        return "Action refusée : code invalide, expiré ou droits insuffisants.";
      case "not-found":
        return "Appareil introuvable dans cette boutique.";
      case "unauthenticated":
        return "Connexion expirée. Connectez-vous de nouveau.";
      case "unavailable":
      case "deadline-exceeded":
        return "Pas de réseau pour le moment. Réessayez dans un instant.";
    }
    return "Le serveur n'a pas pu traiter la demande. Réessayez.";
  }

  static String pourConnexion(IdentiteIndisponible erreur) {
    switch (erreur.message) {
      case "email-already-in-use":
        return "Ce courriel a déjà un compte. Choisissez « J'ai déjà un compte ».";
      case "invalid-email":
        return "Ce courriel n'est pas valide.";
      case "weak-password":
        return "Mot de passe trop court : au moins 6 caractères.";
      case "wrong-password":
      case "invalid-credential":
      case "user-not-found":
        return "Courriel ou mot de passe incorrect.";
      case "operation-not-allowed":
        return "La connexion de ce type n'est pas activée dans Firebase.";
      case "network-request-failed":
        return "Pas de réseau pour le moment. Réessayez dans un instant.";
    }
    return "Connexion impossible pour le moment.";
  }
}
