import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/reglage_de_vente.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

@immutable
final class LigneDePanier {
  const LigneDePanier({
    required this.declinaisonId,
    required this.libelle,
    required this.quantite,
    required this.prixUnitaire,
    this.diviseurDePrix = 1,
    this.prixSouhaite,
    this.prixMinimum,
    this.unite,
    this.reglage,
  });

  final String declinaisonId;
  final String libelle;

  // quantite en unites de base : pieces, ou grammes pour un produit au poids
  final Quantite quantite;

  // prix tape par le vendeur, par piece ou par kilo ; zero tant qu'il manque
  final Montant prixUnitaire;

  // 1 pour une piece, 1000 pour un prix au kilo avec une quantite en grammes
  final int diviseurDePrix;

  // repere affiche au vendeur
  final Montant? prixSouhaite;
  final Montant? prixMinimum;
  final UniteDeBase? unite;
  final ReglageDeVente? reglage;

  UniteDeBase get uniteDeBase {
    if (unite != null) {
      return unite!;
    }
    if (diviseurDePrix == 1) {
      return UniteDeBase.piece;
    }
    return UniteDeBase.gramme;
  }

  bool get prixASaisir => prixUnitaire.francs <= 0;

  Montant get total => prixUnitaire.fois(quantite.unites, diviseur: diviseurDePrix);

  LigneDePanier copier({Quantite? quantite, Montant? prixUnitaire}) {
    return LigneDePanier(
      declinaisonId: declinaisonId,
      libelle: libelle,
      quantite: quantite ?? this.quantite,
      prixUnitaire: prixUnitaire ?? this.prixUnitaire,
      diviseurDePrix: diviseurDePrix,
      prixSouhaite: prixSouhaite,
      prixMinimum: prixMinimum,
      unite: unite,
      reglage: reglage,
    );
  }
}
