import "package:meta/meta.dart";

import "package:go_mystock/noyau/securite/role.dart";

@immutable
final class DemandeDAnnulation {
  const DemandeDAnnulation({
    required this.venteId,
    required this.utilisateurId,
    required this.role,
    required this.motif,
  });

  final String venteId;

  // le gerant qui approuve : il est inscrit sur chaque mouvement de remise en stock
  final String utilisateurId;
  final Role role;
  final String motif;
}
