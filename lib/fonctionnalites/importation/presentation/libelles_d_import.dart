// texte montre a la personne pour chaque code d'erreur de ligne
abstract final class LibellesDImport {
  static String pourLigne(String code) {
    switch (code) {
      case "nom_manquant":
        return "Nom vide ou trop long";
      case "prix_invalide":
        return "Prix invalide (un nombre entier de francs, supérieur à 0)";
      case "unite_inconnue":
        return "Unité inconnue (pièce ou kg)";
      case "seuil_invalide":
        return "Seuil d'alerte invalide";
      case "code_barres_en_double":
        return "Code-barres déjà présent plus haut dans le fichier";
      case "code_barres_deja_utilise":
        return "Code-barres déjà utilisé par un autre produit";
      case "produit_invalide":
        return "Produit refusé par les règles du catalogue";
      case "permission_refusee":
        return "Votre rôle ne permet pas cette action";
    }
    return "Ligne refusée";
  }

  static String pourFichier(String code) {
    switch (code) {
      case "fichier_vide":
        return "Le fichier ne contient aucun produit.";
      case "fichier_trop_long":
        return "Le fichier dépasse 500 produits. Découpez-le en plusieurs fichiers.";
      case "colonnes_manquantes":
        return "Les colonnes « nom » et « prix » sont obligatoires sur la première ligne.";
      case "permission_refusee":
        return "Votre rôle ne permet pas d'importer des produits.";
    }
    return "Ce fichier n'a pas pu être lu.";
  }
}
