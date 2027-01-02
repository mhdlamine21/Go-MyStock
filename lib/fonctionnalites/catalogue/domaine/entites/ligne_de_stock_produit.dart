import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

// une ligne de la liste de stock : le produit, son prix et ce qu'il en reste
@immutable
final class LigneDeStockProduit {
  const LigneDeStockProduit({
    required this.declinaisonId,
    required this.produitId,
    required this.libelle,
    required this.unite,
    required this.prixDeVente,
    required this.stock,
    this.seuilDAlerte,
    this.cheminPhoto,
  });

  final String declinaisonId;
  final String produitId;
  final String libelle;
  final UniteDeBase unite;
  final Montant prixDeVente;
  final Quantite stock;
  final int? seuilDAlerte;
  final String? cheminPhoto;

  bool get estEnRupture => !stock.estPositive;

  // un stock negatif est une anomalie visible, pas une simple rupture
  bool get estEnAnomalie => stock.estNegative;

  bool get estSousLeSeuil {
    final seuil = seuilDAlerte;
    if (seuil == null || estEnRupture) {
      return false;
    }
    return stock.unites <= seuil;
  }
}
