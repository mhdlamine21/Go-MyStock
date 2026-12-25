import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/stock/domaine/entites/mouvement_de_stock.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/types/quantite.dart";

@immutable
final class LigneDeComptage {
  const LigneDeComptage({
    required this.declinaisonId,
    required this.lotId,
    required this.quantiteComptee,
  });

  final String declinaisonId;
  final String lotId;
  final Quantite quantiteComptee;
}

@immutable
final class DemandeDInventaire {
  const DemandeDInventaire({
    required this.inventaireId,
    required this.boutiqueId,
    required this.emplacementId,
    required this.utilisateurId,
    required this.role,
    required this.lignes,
    this.note,
  });

  // sert aussi d'identifiant d'idempotence de l'operation
  final String inventaireId;
  final String boutiqueId;
  final String emplacementId;
  final String utilisateurId;
  final Role role;
  final List<LigneDeComptage> lignes;
  final String? note;
}

@immutable
final class EcartDInventaire {
  const EcartDInventaire({
    required this.declinaisonId,
    required this.lotId,
    required this.theorique,
    required this.compte,
  });

  final String declinaisonId;
  final String lotId;
  final Quantite theorique;
  final Quantite compte;

  // positif : plus de stock que prevu, negatif : manquant
  Quantite get ecart => compte - theorique;

  bool get aUnEcart => !ecart.estZero;
}

@immutable
final class ResumeDInventaire {
  const ResumeDInventaire({required this.ecarts, required this.mouvements});

  // une entree par lot compte, ecart nul compris
  final List<EcartDInventaire> ecarts;
  final List<MouvementDeStock> mouvements;

  List<EcartDInventaire> get ecartsNonNuls => ecarts.where((ecart) => ecart.aUnEcart).toList();
}
