import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/lot.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

@immutable
final class SituationDeLot {
  const SituationDeLot({required this.lot, required this.stock, this.coutUnitaire});

  final Lot lot;
  final Quantite stock;

  // null si le cout n'est pas connu, par exemple lot importe sans prix d'achat
  final Montant? coutUnitaire;
}

@immutable
final class SituationDeDeclinaison {
  const SituationDeDeclinaison({
    required this.declinaisonId,
    required this.libelle,
    required this.stockTotal,
    required this.lots,
    this.diviseurDePrix = 1,
    this.unite = UniteDeBase.piece,
    this.seuilDAlerte,
    this.codeBarres,
  });

  final String declinaisonId;
  final String libelle;

  // somme de tous les mouvements, ceux sans lot compris
  final Quantite stockTotal;
  final List<SituationDeLot> lots;
  final int diviseurDePrix;
  final UniteDeBase unite;
  final Quantite? seuilDAlerte;

  // deux produits qui portent le meme code ne peuvent pas etre scannes sans ambiguite
  final String? codeBarres;
}

// photo de la boutique a un instant : ce que le tableau de bord sait calculer sans autre lecture
@immutable
final class SituationDeBoutique {
  const SituationDeBoutique({
    required this.declinaisons,
    required this.ventesDuJour,
    required this.nombreDeVentesDuJour,
  });

  final List<SituationDeDeclinaison> declinaisons;
  final Montant ventesDuJour;
  final int nombreDeVentesDuJour;
}
