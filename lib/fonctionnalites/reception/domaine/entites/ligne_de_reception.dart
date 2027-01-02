import "package:meta/meta.dart";

import "package:go_mystock/noyau/types/date_calendaire.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

@immutable
final class LigneDeReception {
  const LigneDeReception({
    required this.declinaisonId,
    required this.libelle,
    required this.nombreDeConditionnements,
    required this.coutUnitaire,
    this.tailleDuConditionnement = 1,
    this.numeroDeLot,
    this.datePeremption,
    this.diviseurDePrix = 1,
    this.dateExpirationObligatoire = false,
  });

  final String declinaisonId;
  final String libelle;

  // 5 cartons de 24 : nombreDeConditionnements 5, tailleDuConditionnement 24
  final int nombreDeConditionnements;
  final int tailleDuConditionnement;

  // prix d'achat par unite de vente, jamais montre au vendeur
  final Montant coutUnitaire;
  final int diviseurDePrix;
  final String? numeroDeLot;
  final DateCalendaire? datePeremption;
  final bool dateExpirationObligatoire;

  // le stock est toujours compte en unites de base : pieces ou grammes
  Quantite get quantiteEnUnitesDeBase {
    return Quantite(nombreDeConditionnements * tailleDuConditionnement);
  }

  Montant get valeur => coutUnitaire.fois(quantiteEnUnitesDeBase.unites, diviseur: diviseurDePrix);
}
