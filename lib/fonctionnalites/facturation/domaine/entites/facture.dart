import "package:meta/meta.dart";

import "package:go_mystock/noyau/types/erreur_metier.dart";
import "package:go_mystock/noyau/types/montant.dart";

@immutable
final class LigneDeFacture {
  const LigneDeFacture({
    required this.libelle,
    required this.quantite,
    required this.prixUnitaire,
    this.diviseurDePrix = 1,
  });

  final String libelle;
  final int quantite;
  final Montant prixUnitaire;
  // 1 pour une piece, 1000 pour un prix au kilo avec quantite en grammes
  final int diviseurDePrix;

  Montant get totalLigne => prixUnitaire.fois(quantite, diviseur: diviseurDePrix);
}

@immutable
final class FactureBoutique {
  const FactureBoutique({
    required this.numero,
    required this.nomBoutique,
    required this.nomClient,
    required this.lignes,
    required this.dateEmission,
    this.telephoneBoutique,
    this.remise = const Montant(0),
  });

  final String numero;
  final String nomBoutique;
  final String? telephoneBoutique;
  final String nomClient;
  final List<LigneDeFacture> lignes;
  final DateTime dateEmission;
  final Montant remise;

  Montant get sousTotal {
    var total = 0;
    for (final ligne in lignes) {
      total += ligne.totalLigne.francs;
    }
    return Montant(total);
  }

  Montant get total {
    final reste = sousTotal.francs - remise.francs;
    if (reste < 0) {
      return const Montant(0);
    }
    return Montant(reste);
  }
}

final class FactureInvalide extends ErreurMetier {
  const FactureInvalide(String message) : super("facture_invalide", message);
}
