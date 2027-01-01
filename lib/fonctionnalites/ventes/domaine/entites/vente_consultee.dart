import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/mode_de_paiement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

@immutable
final class LigneConsultee {
  const LigneConsultee({
    required this.libelle,
    required this.quantite,
    required this.diviseurDePrix,
    required this.totalLigne,
    this.unite,
  });

  final String libelle;
  final Quantite quantite;
  final int diviseurDePrix;
  final Montant totalLigne;
  final UniteDeBase? unite;
}

// lecture seule d'une vente deja enregistree : sert a l'historique et a l'annulation
@immutable
final class VenteConsultee {
  const VenteConsultee({
    required this.id,
    required this.creeLe,
    required this.utilisateurId,
    required this.total,
    required this.modeDePaiement,
    required this.statut,
    required this.lignes,
    this.remiseApprouveePar,
  });

  final String id;
  final DateTime creeLe;
  final String utilisateurId;
  final Montant total;
  final ModeDePaiement modeDePaiement;
  final StatutDeVente statut;
  final List<LigneConsultee> lignes;

  // le gerant qui a approuve une remise au-dessus du plafond, s'il y en a eu une
  final String? remiseApprouveePar;

  bool get estAnnulee => statut == StatutDeVente.annulee;
}
