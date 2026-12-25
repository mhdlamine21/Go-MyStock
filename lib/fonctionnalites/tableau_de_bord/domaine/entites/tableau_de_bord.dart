import "package:meta/meta.dart";

import "package:go_mystock/noyau/types/montant.dart";

// dans l'ordre de priorite : la premiere tache est la plus urgente
enum TypeDeTache {
  lotsExpires,
  peremptionUrgente,
  anomaliesDeStock,
  codesBarresEnDouble,
  ruptures,
  peremptionProche,
  stockBas,
  peremptionLointaine,
}

@immutable
final class TacheDuJour {
  const TacheDuJour({
    required this.type,
    required this.declinaisonIds,
    this.perteEstimee,
  });

  final TypeDeTache type;

  // produits concernes, dans l'ordre d'affichage, sans doublon
  final List<String> declinaisonIds;

  // valeur d'achat du stock concerne, null pour un role qui ne voit pas les prix d'achat
  final Montant? perteEstimee;

  int get nombre => declinaisonIds.length;
}

@immutable
final class IndicateursDuJour {
  const IndicateursDuJour({
    required this.ventesDuJour,
    required this.nombreDeVentes,
    required this.nombreDeProduitsEnStock,
    required this.nombreDAlertes,
  });

  final Montant ventesDuJour;
  final int nombreDeVentes;
  final int nombreDeProduitsEnStock;
  final int nombreDAlertes;
}

@immutable
final class TableauDeBord {
  const TableauDeBord({
    required this.indicateurs,
    required this.taches,
    required this.perteExposee,
    required this.coutsIncomplets,
    this.libelles = const {},
  });

  final IndicateursDuJour indicateurs;
  final List<TacheDuJour> taches;

  // valeur d'achat des lots expires ou qui expirent sous 30 jours, null si les prix sont masques
  final Montant? perteExposee;

  // des lots menaces n'ont pas de prix d'achat connu : la perte est sous-estimee
  final bool coutsIncomplets;

  // nom affiche par identifiant de declinaison, pour les listes de l'ecran des alertes
  final Map<String, String> libelles;

  String libelleDe(String declinaisonId) {
    return libelles[declinaisonId] ?? "Produit inconnu";
  }

  bool get estVide => taches.isEmpty;
}
