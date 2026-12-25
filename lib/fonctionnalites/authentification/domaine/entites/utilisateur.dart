import "package:meta/meta.dart";

import "package:go_mystock/noyau/securite/role.dart";

@immutable
final class Utilisateur {
  const Utilisateur({
    required this.id,
    required this.boutiqueId,
    required this.nom,
    required this.role,
    required this.estActif,
  });

  final String id;
  final String boutiqueId;
  final String nom;
  final Role role;
  final bool estActif;
}
