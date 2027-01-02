import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/noyau/types/montant.dart";

// ce que le formulaire de modification pre-remplit : un produit simple et sa declinaison
@immutable
final class FicheDeProduit {
  const FicheDeProduit({
    required this.produitId,
    required this.declinaisonId,
    required this.boutiqueId,
    required this.nom,
    required this.unite,
    required this.prixDeVente,
    this.prixMinimum,
    required this.estArchive,
    this.categorie,
    this.codeBarres,
    this.seuilDAlerte,
    this.cheminPhoto,
  });

  final String produitId;
  final String declinaisonId;
  final String boutiqueId;
  final String nom;
  final UniteDeBase unite;
  final Montant prixDeVente;
  final Montant? prixMinimum;
  final bool estArchive;
  final String? categorie;
  final String? codeBarres;
  final int? seuilDAlerte;
  final String? cheminPhoto;
}
