import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/ventes/domaine/entites/ligne_de_panier.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/mode_de_paiement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/remise.dart";
import "package:go_mystock/noyau/securite/role.dart";

@immutable
final class DemandeDeVente {
  const DemandeDeVente({
    required this.venteId,
    required this.boutiqueId,
    required this.emplacementId,
    required this.utilisateurId,
    required this.role,
    required this.lignes,
    required this.modeDePaiement,
    this.remise,
    this.approbateurId,
    this.clientNom,
    this.derogationLotsExpires = false,
    this.motifDerogation,
  });

  // genere sur l'appareil, sert aussi d'identifiant d'idempotence de l'operation
  final String venteId;
  final String boutiqueId;
  final String emplacementId;
  final String utilisateurId;
  final Role role;
  final List<LigneDePanier> lignes;
  final ModeDePaiement modeDePaiement;
  final Remise? remise;

  // le gerant qui a saisi son code pour cette remise, null sans approbation
  final String? approbateurId;
  bool get remiseApprouvee => approbateurId != null;
  final String? clientNom;

  // le gerant seul peut vendre un lot expire, avec un motif trace
  final bool derogationLotsExpires;
  final String? motifDerogation;
}
