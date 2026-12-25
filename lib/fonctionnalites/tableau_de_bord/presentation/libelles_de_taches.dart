import "package:go_mystock/fonctionnalites/tableau_de_bord/domaine/entites/tableau_de_bord.dart";
import "package:go_mystock/noyau/composants/nom_icone.dart";
import "package:go_mystock/noyau/composants/pastille_statut.dart";

// phrases pour le commercant : chaque tache dit quoi faire, pas seulement ce qui ne va pas
abstract final class LibellesDeTaches {
  static String titre(TypeDeTache type, int nombre) {
    final seul = nombre == 1;
    switch (type) {
      case TypeDeTache.lotsExpires:
        if (seul) {
          return "1 lot expiré à retirer de la vente";
        }
        return "$nombre lots expirés à retirer de la vente";
      case TypeDeTache.peremptionUrgente:
        if (seul) {
          return "1 produit à écouler vite (périme sous 7 jours)";
        }
        return "$nombre produits à écouler vite (périment sous 7 jours)";
      case TypeDeTache.anomaliesDeStock:
        if (seul) {
          return "1 produit avec un stock négatif à vérifier";
        }
        return "$nombre produits avec un stock négatif à vérifier";
      case TypeDeTache.codesBarresEnDouble:
        return "$nombre produits partagent un code-barres : corrigez-en un";
      case TypeDeTache.ruptures:
        if (seul) {
          return "1 produit en rupture";
        }
        return "$nombre produits en rupture";
      case TypeDeTache.peremptionProche:
        if (seul) {
          return "1 produit à surveiller (péremption proche)";
        }
        return "$nombre produits à surveiller (péremption proche)";
      case TypeDeTache.stockBas:
        if (seul) {
          return "1 produit bientôt en rupture";
        }
        return "$nombre produits bientôt en rupture";
      case TypeDeTache.peremptionLointaine:
        if (seul) {
          return "1 produit périme dans 2 à 3 mois";
        }
        return "$nombre produits périment dans 2 à 3 mois";
    }
  }

  static NomIcone icone(TypeDeTache type) {
    switch (type) {
      case TypeDeTache.lotsExpires:
      case TypeDeTache.peremptionUrgente:
        return NomIcone.peremption;
      case TypeDeTache.anomaliesDeStock:
      case TypeDeTache.codesBarresEnDouble:
        return NomIcone.avertissement;
      case TypeDeTache.ruptures:
      case TypeDeTache.stockBas:
        return NomIcone.produits;
      case TypeDeTache.peremptionProche:
      case TypeDeTache.peremptionLointaine:
        return NomIcone.calendrier;
    }
  }

  static TypeDePastille gravite(TypeDeTache type) {
    switch (type) {
      case TypeDeTache.lotsExpires:
      case TypeDeTache.peremptionUrgente:
      case TypeDeTache.anomaliesDeStock:
      case TypeDeTache.ruptures:
        return TypeDePastille.erreur;
      case TypeDeTache.peremptionProche:
      case TypeDeTache.stockBas:
      case TypeDeTache.codesBarresEnDouble:
        return TypeDePastille.avertissement;
      case TypeDeTache.peremptionLointaine:
        return TypeDePastille.info;
    }
  }

  // mot court affiche dans la pastille : la couleur ne porte jamais l'info seule
  static String urgence(TypeDeTache type) {
    switch (gravite(type)) {
      case TypeDePastille.erreur:
        return "Urgent";
      case TypeDePastille.avertissement:
        return "À surveiller";
      case TypeDePastille.info:
        return "À prévoir";
      case TypeDePastille.succes:
      case TypeDePastille.neutre:
        return "Information";
    }
  }
}
