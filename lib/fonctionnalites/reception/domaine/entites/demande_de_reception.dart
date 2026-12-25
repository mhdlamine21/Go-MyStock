import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/reception/domaine/entites/ligne_de_reception.dart";
import "package:go_mystock/noyau/securite/role.dart";

@immutable
final class DemandeDeReception {
  const DemandeDeReception({
    required this.receptionId,
    required this.boutiqueId,
    required this.emplacementId,
    required this.utilisateurId,
    required this.role,
    required this.lignes,
    this.fournisseurNom,
  });

  // genere sur l'appareil, sert aussi d'identifiant d'idempotence de l'operation
  final String receptionId;
  final String boutiqueId;
  final String emplacementId;
  final String utilisateurId;
  final Role role;
  final List<LigneDeReception> lignes;
  final String? fournisseurNom;
}
