import "package:go_mystock/noyau/types/montant.dart";

class LigneDuRecap {
  const LigneDuRecap({
    required this.venteId,
    required this.quantite,
    required this.diviseurDePrix,
    required this.prixUnitaire,
    this.prixSouhaite,
    this.coutUnitaire,
  });

  final String venteId;
  final int quantite;
  final int diviseurDePrix;
  final Montant prixUnitaire;
  final Montant? prixSouhaite;
  final Montant? coutUnitaire;
}

class RecapDuJour {
  const RecapDuJour({
    required this.ventesNegociees,
    required this.ventesAPerte,
    required this.ecartTotal,
  });

  final int ventesNegociees;
  final int ventesAPerte;

  // francs accordes en dessous des prix souhaites
  final Montant ecartTotal;
}

abstract final class CalculateurDeRecap {
  static RecapDuJour calculer(List<LigneDuRecap> lignes) {
    final negociees = <String>{};
    final aPerte = <String>{};
    var ecart = Montant.zero;

    for (final ligne in lignes) {
      final prix = ligne.prixUnitaire.francs;
      final souhaite = ligne.prixSouhaite;
      if (souhaite != null && prix < souhaite.francs) {
        negociees.add(ligne.venteId);
        final difference = Montant(souhaite.francs - prix);
        ecart = ecart + difference.fois(ligne.quantite, diviseur: ligne.diviseurDePrix);
      }
      final cout = ligne.coutUnitaire;
      if (cout != null && prix < cout.francs) {
        aPerte.add(ligne.venteId);
      }
    }

    return RecapDuJour(
      ventesNegociees: negociees.length,
      ventesAPerte: aPerte.length,
      ecartTotal: ecart,
    );
  }
}
