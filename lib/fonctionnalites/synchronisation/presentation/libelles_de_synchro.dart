import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/operation_en_attente.dart";

abstract final class LibellesDeSynchro {
  static String type(TypeDOperation type) {
    switch (type) {
      case TypeDOperation.vente:
        return "Vente";
      case TypeDOperation.reception:
        return "Réception";
      case TypeDOperation.mouvementsDeStock:
        return "Mouvement de stock";
      case TypeDOperation.produit:
        return "Produit";
      case TypeDOperation.annulationDeVente:
        return "Annulation de vente";
      case TypeDOperation.utilisateur:
        return "Compte utilisateur";
      case TypeDOperation.parametres:
        return "Nom de la boutique";
    }
  }

  static String statut(StatutOperation statut) {
    switch (statut) {
      case StatutOperation.enAttente:
        return "En attente";
      case StatutOperation.bloquee:
        return "Bloquée";
      case StatutOperation.abandonnee:
        return "Écartée";
      case StatutOperation.envoyee:
        return "Envoyée";
    }
  }

  static String resume(int enAttente, int bloquees, int abandonnees) {
    return "$enAttente en attente · $bloquees bloquée(s) · $abandonnees écartée(s)";
  }

  // NOTE: le senegal est en utc sans heure d'ete, l'heure utc est l'heure locale
  static String date(DateTime instant) {
    final utc = instant.toUtc();
    final jour = utc.day.toString().padLeft(2, "0");
    final mois = utc.month.toString().padLeft(2, "0");
    final heures = utc.hour.toString().padLeft(2, "0");
    final minutes = utc.minute.toString().padLeft(2, "0");
    return "$jour/$mois $heures:$minutes";
  }
}
