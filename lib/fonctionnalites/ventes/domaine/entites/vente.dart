import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/stock/domaine/services/allocateur_fefo.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/mode_de_paiement.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

enum StatutDeVente { validee, annulee }

@immutable
final class LigneDeVente {
  const LigneDeVente({
    required this.id,
    required this.declinaisonId,
    required this.libelle,
    required this.quantite,
    required this.prixUnitaire,
    this.prixSouhaite,
    required this.diviseurDePrix,
    required this.totalLigne,
    required this.allocations,
    this.montantPaye,
  });

  final String id;
  final String declinaisonId;
  final String libelle;
  final Quantite quantite;
  final Montant prixUnitaire;
  final Montant? prixSouhaite;
  final int diviseurDePrix;
  final Montant totalLigne;
  final Montant? montantPaye;

  Montant get paye => montantPaye ?? totalLigne;

  // lots reellement debites, depassement compris
  final List<LigneDAllocation> allocations;
}

@immutable
final class Vente {
  const Vente({
    required this.id,
    required this.boutiqueId,
    required this.emplacementId,
    required this.utilisateurId,
    required this.creeLe,
    required this.lignes,
    required this.sousTotal,
    required this.remiseMontant,
    required this.total,
    required this.modeDePaiement,
    required this.statut,
    this.montantRecu,
    this.remisePourcentage,
    this.clientNom,
    this.motifDerogation,
    this.remiseApprouveePar,
  });

  final String id;
  final String boutiqueId;
  final String emplacementId;
  final String utilisateurId;
  final DateTime creeLe;
  final List<LigneDeVente> lignes;
  final Montant sousTotal;
  final Montant remiseMontant;
  final int? remisePourcentage;
  final Montant total;
  final Montant? montantRecu;

  // argent reellement entre en caisse (egal au total si tout est paye comptant)
  Montant get argentRecu => montantRecu ?? total;
  final ModeDePaiement modeDePaiement;
  final StatutDeVente statut;
  final String? clientNom;
  final String? motifDerogation;

  // le gerant qui a approuve une remise au-dessus du plafond du vendeur
  final String? remiseApprouveePar;
}

// stock insuffisant : la vente est faite, l'ecart est signale au gerant
@immutable
final class AnomalieDeStock {
  const AnomalieDeStock({
    required this.declinaisonId,
    required this.quantiteManquante,
    required this.lotId,
  });

  final String declinaisonId;
  final Quantite quantiteManquante;
  final String? lotId;
}

@immutable
final class ResumeDeVente {
  const ResumeDeVente({required this.vente, required this.anomalies});

  final Vente vente;
  final List<AnomalieDeStock> anomalies;

  bool get aDesAnomalies => anomalies.isNotEmpty;
}
