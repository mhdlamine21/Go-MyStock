import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/fiche_de_produit.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/ligne_de_stock_produit.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/noyau/types/montant.dart";

abstract interface class DepotDeProduits {
  Future<bool> codeBarresExiste({required String boutiqueId, required String codeBarres});

  // ecrit le produit et sa declinaison par defaut en une seule transaction
  Future<void> creerProduitSimple({
    required String produitId,
    required String declinaisonId,
    required String boutiqueId,
    required String nom,
    required UniteDeBase unite,
    required Montant prixDeVente,
    required DateTime creeLe,
    String? categorie,
    String? codeBarres,
    int? seuilDAlerte,
    String? auteurId,
    String? cheminPhoto,
  });

  // liste triee par nom avec le stock courant, filtree par texte si fourni
  Future<List<LigneDeStockProduit>> listerAvecStock({
    required String boutiqueId,
    String texte = "",
  });

  // un autre produit que celui-ci porte deja ce code-barres, archives compris
  Future<bool> codeBarresPrisParUnAutre({
    required String boutiqueId,
    required String codeBarres,
    required String declinaisonId,
  });

  Future<FicheDeProduit?> trouverFiche(String declinaisonId);

  // met a jour le produit et sa declinaison en une seule transaction
  Future<void> modifierProduitSimple({
    required String declinaisonId,
    required String nom,
    required Montant prixDeVente,
    required DateTime modifieLe,
    String? categorie,
    Montant? prixMinimum,
    String? codeBarres,
    int? seuilDAlerte,
    String? auteurId,
    String? cheminPhoto,
  });

  // le produit disparait des listes mais reste lisible dans l'historique
  Future<void> archiverProduit({required String declinaisonId, required DateTime modifieLe});

  // produits archives de la boutique, tries par nom
  Future<List<FicheDeProduit>> listerArchives(String boutiqueId);

  // remet le produit et sa declinaison en rayon, historique intact
  Future<void> restaurerProduit({required String declinaisonId, required DateTime modifieLe});
}
