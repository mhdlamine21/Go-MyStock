import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/types/montant.dart";

// un produit simple : une declinaison par defaut, les variantes viendront ensuite
@immutable
final class DemandeDeProduit {
  const DemandeDeProduit({
    required this.boutiqueId,
    required this.role,
    required this.nom,
    required this.unite,
    required this.prixDeVente,
    this.categorie,
    this.codeBarres,
    this.seuilDAlerte,
    this.auteurId,
    this.cheminPhoto,
  });

  final String boutiqueId;
  final Role role;
  final String nom;
  final UniteDeBase unite;

  // prix par unite de vente : la piece, ou le kilo
  final Montant prixDeVente;
  final String? categorie;
  final String? codeBarres;

  // en unites de base : sous ce stock le produit apparait dans les alertes
  final int? seuilDAlerte;

  // utilisateur qui cree le produit
  final String? auteurId;
  final String? cheminPhoto;
}
