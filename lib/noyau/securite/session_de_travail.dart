import "package:meta/meta.dart";

import "package:go_mystock/noyau/securite/role.dart";

// qui travaille, dans quelle boutique et avec quel role : alimentee par la connexion
@immutable
final class SessionDeTravail {
  const SessionDeTravail({
    required this.utilisateurId,
    required this.nomAffiche,
    required this.role,
    required this.boutiqueId,
    required this.emplacementId,
  });

  final String utilisateurId;
  final String nomAffiche;
  final Role role;
  final String boutiqueId;
  final String emplacementId;
}
