import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/types/quantite.dart";

@immutable
final class DemandeDePerte {
  const DemandeDePerte({
    required this.operationId,
    required this.boutiqueId,
    required this.emplacementId,
    required this.utilisateurId,
    required this.role,
    required this.declinaisonId,
    required this.quantite,
    required this.type,
    required this.motif,
    this.lotId,
  });

  final String operationId;
  final String boutiqueId;
  final String emplacementId;
  final String utilisateurId;
  final Role role;
  final String declinaisonId;
  final Quantite quantite;

  // perte, casse ou don
  final TypeDeMouvement type;

  // alimente le rapport des pertes par motif : peremption, vol, casse, don...
  final String motif;

  // sans lot indique, les lots sont consommes dans l'ordre fefo, expires compris
  final String? lotId;
}
