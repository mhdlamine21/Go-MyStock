import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";

// un produit tel que le serveur le rend : etat complet, la modification la plus recente gagne
@immutable
final class ProduitRecu {
  const ProduitRecu({
    required this.id,
    required this.boutiqueId,
    required this.nom,
    required this.unite,
    required this.estArchive,
    required this.creeLe,
    required this.modifieLe,
    this.categorie,
  });

  factory ProduitRecu.depuisJson(Map<Object?, Object?> json) {
    return ProduitRecu(
      id: json["id"]! as String,
      boutiqueId: json["boutiqueId"]! as String,
      nom: json["nom"]! as String,
      categorie: json["categorie"] as String?,
      unite: UniteDeBase.values.byName(json["unite"]! as String),
      estArchive: json["estArchive"]! as bool,
      creeLe: DateTime.parse(json["creeLe"]! as String).toUtc(),
      modifieLe: DateTime.parse(json["modifieLe"]! as String).toUtc(),
    );
  }

  final String id;
  final String boutiqueId;
  final String nom;
  final String? categorie;
  final UniteDeBase unite;
  final bool estArchive;
  final DateTime creeLe;
  final DateTime modifieLe;
}

@immutable
final class DeclinaisonRecue {
  const DeclinaisonRecue({
    required this.id,
    required this.produitId,
    required this.libelle,
    required this.prixDeVente,
    required this.estParDefaut,
    required this.estArchive,
    required this.creeLe,
    required this.modifieLe,
    this.codeBarres,
    this.seuilDAlerte,
  });

  factory DeclinaisonRecue.depuisJson(Map<Object?, Object?> json) {
    return DeclinaisonRecue(
      id: json["id"]! as String,
      produitId: json["produitId"]! as String,
      libelle: json["libelle"]! as String,
      codeBarres: json["codeBarres"] as String?,
      prixDeVente: json["prixDeVente"]! as int,
      seuilDAlerte: json["seuilDAlerte"] as int?,
      estParDefaut: json["estParDefaut"]! as bool,
      estArchive: json["estArchive"]! as bool,
      creeLe: DateTime.parse(json["creeLe"]! as String).toUtc(),
      modifieLe: DateTime.parse(json["modifieLe"]! as String).toUtc(),
    );
  }

  final String id;
  final String produitId;
  final String libelle;
  final String? codeBarres;
  final int prixDeVente;
  final int? seuilDAlerte;
  final bool estParDefaut;
  final bool estArchive;
  final DateTime creeLe;
  final DateTime modifieLe;
}

// une page de la reponse du serveur, avec le curseur pour demander la suivante
@immutable
final class LotDeCatalogue {
  const LotDeCatalogue({
    required this.produits,
    required this.declinaisons,
    required this.curseur,
    required this.estComplet,
  });

  final List<ProduitRecu> produits;
  final List<DeclinaisonRecue> declinaisons;
  final String? curseur;

  // faux : le serveur a encore des documents, il faut redemander a partir du curseur
  final bool estComplet;
}

@immutable
final class BilanDeTelechargement {
  const BilanDeTelechargement({
    required this.produitsAppliques,
    required this.declinaisonsAppliquees,
    required this.nombreDePages,
    required this.nombreDeCodesEnDouble,
  });

  final int produitsAppliques;
  final int declinaisonsAppliquees;
  final int nombreDePages;

  // deux produits recus avec le meme code-barres : gardes tous les deux, a signaler au gerant
  final int nombreDeCodesEnDouble;
}
