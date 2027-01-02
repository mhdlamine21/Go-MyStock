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
    this.unite = "",
    this.etat = "Payée",
    this.totalConvenu,
  });

  final String libelle;
  final int quantite;
  final Montant prixUnitaire;

  // 1 pour une piece, 1000 pour un prix au kilo avec quantite en grammes
  final int diviseurDePrix;
  final String unite;
  final String etat;
  final Montant? totalConvenu;

  Montant get totalLigne {
    final convenu = totalConvenu;
    if (convenu != null) {
      return convenu;
    }
    return prixUnitaire.fois(quantite, diviseur: diviseurDePrix);
  }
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
    this.nomCaissier,
    this.roleCaissier,
    this.remise = const Montant(0),
    this.montantPaye,
  });

  final String numero;
  final String nomBoutique;
  final String? telephoneBoutique;
  final String nomClient;
  final String? nomCaissier;
  final String? roleCaissier;
  final List<LigneDeFacture> lignes;
  final DateTime dateEmission;
  final Montant remise;
  final Montant? montantPaye;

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

  Montant get paye {
    final saisi = montantPaye;
    if (saisi == null) {
      return total;
    }
    return saisi;
  }

  Montant get resteAPayer {
    final reste = total.francs - paye.francs;
    if (reste < 0) {
      return const Montant(0);
    }
    return Montant(reste);
  }
}

final class FactureInvalide extends ErreurMetier {
  const FactureInvalide(String message) : super("facture_invalide", message);
}
