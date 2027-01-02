import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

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
final class AlerteDeLot {
  const AlerteDeLot({
    required this.declinaisonId,
    required this.lotId,
    required this.produit,
    required this.numeroDeLot,
    required this.reste,
    required this.unite,
    required this.datePeremption,
  });

  final String declinaisonId;
  final String lotId;
  final String produit;
  final String numeroDeLot;
  final Quantite reste;
  final UniteDeBase unite;
  final DateCalendaire datePeremption;
}

@immutable
final class TacheDuJour {
  const TacheDuJour({
    required this.type,
    required this.declinaisonIds,
    this.perteEstimee,
    this.lots = const [],
  });

  final TypeDeTache type;

  // produits concernes, dans l'ordre d'affichage, sans doublon
  final List<String> declinaisonIds;

  // detail par lot pour les alertes d'expiration
  final List<AlerteDeLot> lots;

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
