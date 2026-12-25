import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/stock/domaine/entites/lot.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/mouvement_de_stock.dart";
import "package:go_mystock/noyau/types/montant.dart";

@immutable
final class Reception {
  const Reception({
    required this.id,
    required this.lots,
    required this.coutsParLot,
    required this.mouvements,
    required this.valeurTotale,
    this.fournisseurNom,
  });

  final String id;
  final List<Lot> lots;

  // identifiant du lot vers son prix d'achat unitaire
  final Map<String, Montant> coutsParLot;
  final List<MouvementDeStock> mouvements;
  final Montant valeurTotale;
  final String? fournisseurNom;
}
