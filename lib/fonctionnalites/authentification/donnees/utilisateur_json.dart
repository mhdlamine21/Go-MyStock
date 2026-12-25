// contrat partage avec les cloud functions : nom, role et statut, jamais de code secret
Map<String, Object?> utilisateurVersJson({
  required String id,
  required String boutiqueId,
  required String nom,
  required String role,
  required bool estActif,
  required DateTime modifieLe,
}) {
  return {
    "id": id,
    "boutiqueId": boutiqueId,
    "nom": nom,
    "role": role,
    "estActif": estActif,
    "modifieLe": modifieLe.toUtc().toIso8601String(),
  };
}
