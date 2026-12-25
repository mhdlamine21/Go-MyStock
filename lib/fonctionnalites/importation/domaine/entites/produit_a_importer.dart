import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/noyau/types/montant.dart";

// une ligne de fichier lue et verifiee, pas encore ecrite dans le catalogue
@immutable
final class ProduitAImporter {
  const ProduitAImporter({
    required this.numeroDeLigne,
    required this.nom,
    required this.unite,
    required this.prixDeVente,
    this.categorie,
    this.codeBarres,
    this.seuilDAlerte,
  });

  // numero dans le fichier, en comptant l'en-tete comme ligne 1
  final int numeroDeLigne;
  final String nom;
  final UniteDeBase unite;
  final Montant prixDeVente;
  final String? categorie;
  final String? codeBarres;
  final int? seuilDAlerte;
}

@immutable
final class ErreurDeLigneImport {
  const ErreurDeLigneImport({required this.numeroDeLigne, required this.code});

  final int numeroDeLigne;

  // nom_manquant, prix_invalide, unite_inconnue, seuil_invalide, code_barres_en_double,
  // code_barres_deja_utilise, produit_invalide, permission_refusee
  final String code;
}

@immutable
final class ApercuDImport {
  const ApercuDImport({required this.produits, required this.erreurs});

  final List<ProduitAImporter> produits;
  final List<ErreurDeLigneImport> erreurs;

  int get nombreDeLignes => produits.length + erreurs.length;

  bool get peutImporter => produits.isNotEmpty;
}

@immutable
final class BilanDImport {
  const BilanDImport({required this.nombreCrees, required this.erreurs});

  final int nombreCrees;
  final List<ErreurDeLigneImport> erreurs;
}
