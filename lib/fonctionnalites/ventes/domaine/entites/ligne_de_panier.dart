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
    this.totalConvenu,
    this.diviseurDePrix = 1,
    this.prixSouhaite,
    this.prixMinimum,
    this.unite,
    this.reglage,
    this.prixModifieManuellement = false,
  });

  final String declinaisonId;
  final String libelle;

  // quantite en unites de base : pieces, ou grammes pour un produit au poids
  final Quantite quantite;

  // prix tape par le vendeur, par piece ou par kilo ; zero tant qu'il manque
  final Montant prixUnitaire;
  final Montant? totalConvenu;

  // 1 pour une piece, 1000 pour un prix au kilo avec une quantite en grammes
  final int diviseurDePrix;

  // repere affiche au vendeur
  final Montant? prixSouhaite;
  final Montant? prixMinimum;
  final UniteDeBase? unite;
  final ReglageDeVente? reglage;
  final bool prixModifieManuellement;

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

  // ce que le client paie : le montant convenu s'il existe, sinon prix x quantite
  Montant get total =>
      totalConvenu ?? prixUnitaire.fois(quantite.unites, diviseur: diviseurDePrix);

  LigneDePanier copier({
    Quantite? quantite,
    Montant? prixUnitaire,
    Montant? totalConvenu,
    bool? prixModifieManuellement,
  }) {
    final estModifie = prixModifieManuellement ?? this.prixModifieManuellement;
    var convenu = totalConvenu;
    if (convenu == null) {
      if (quantite == null && prixUnitaire == null) {
        convenu = this.totalConvenu;
      } else if (prixUnitaire == null && estModifie) {
        // si le vendeur a tape un montant total a la main, on le garde
        convenu = this.totalConvenu;
      }
    }
    return LigneDePanier(
      declinaisonId: declinaisonId,
      libelle: libelle,
      quantite: quantite ?? this.quantite,
      prixUnitaire: prixUnitaire ?? this.prixUnitaire,
      totalConvenu: convenu,
      diviseurDePrix: diviseurDePrix,
      prixSouhaite: prixSouhaite,
      prixMinimum: prixMinimum,
      unite: unite,
      reglage: reglage,
      prixModifieManuellement: estModifie,
    );
  }
}
