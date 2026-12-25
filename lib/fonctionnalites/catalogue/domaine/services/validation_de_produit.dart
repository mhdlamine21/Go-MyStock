import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/erreurs_de_catalogue.dart";
import "package:go_mystock/noyau/types/erreur_metier.dart";
import "package:go_mystock/noyau/types/montant.dart";

// regles communes a la creation et a la modification d'un produit
abstract final class ValidationDeProduit {
  static const int LONGUEUR_NOM_MAXIMUM = 200;
  static const int LONGUEUR_CATEGORIE_MAXIMUM = 80;

  static ErreurMetier? verifier({
    required String nom,
    required Montant prixDeVente,
    int? seuilDAlerte,
    String? categorie,
  }) {
    if (nom.isEmpty || nom.length > LONGUEUR_NOM_MAXIMUM) {
      return const ProduitInvalide("le nom du produit est obligatoire");
    }
    if (!prixDeVente.estPositif) {
      return const ProduitInvalide("le prix de vente doit etre positif");
    }
    if (seuilDAlerte != null && seuilDAlerte < 0) {
      return const ProduitInvalide("le seuil d'alerte ne peut pas etre negatif");
    }
    if (categorie != null && categorie.length > LONGUEUR_CATEGORIE_MAXIMUM) {
      return const ProduitInvalide("la categorie est trop longue");
    }
    return null;
  }

  static String? nettoyer(String? texte) {
    final nettoye = texte?.trim();
    if (nettoye == null || nettoye.isEmpty) {
      return null;
    }
    return nettoye;
  }
}
