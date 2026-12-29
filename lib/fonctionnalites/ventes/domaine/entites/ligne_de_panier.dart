import "package:meta/meta.dart";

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
  });

  final String declinaisonId;
  final String libelle;

  // quantite en unites de base : pieces, ou grammes pour un produit au poids
  final Quantite quantite;

  // prix par unite de vente : la piece, ou le kilo
  final Montant prixUnitaire;

  // 1 pour une piece, 1000 pour un prix au kilo avec une quantite en grammes
  final int diviseurDePrix;

  Montant get total => prixUnitaire.fois(quantite.unites, diviseur: diviseurDePrix);
}
