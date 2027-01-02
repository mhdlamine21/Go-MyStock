import "package:meta/meta.dart";

import "package:go_mystock/noyau/securite/role.dart";

@immutable
final class ResumeNotification {
  const ResumeNotification({required this.titre, required this.corps});

  final String titre;
  final String corps;
}

abstract final class ResumeDeNotifications {
  // au plus un resume par jour
  static bool doitEnvoyerAujourdhui({
    required String? dernierJour,
    required String aujourdhuiIso,
  }) {
    return dernierJour != aujourdhuiIso;
  }

  // gerant et magasinier recoivent tout ; le vendeur uniquement son inventaire
  static ResumeNotification? generer({
    required Role role,
    required List<String> lotsExpirant,
    required List<String> produitsStockBas,
    required List<String> inventairesAFaire,
  }) {
    final parties = <String>[];
    if (role != Role.vendeur) {
      if (lotsExpirant.isNotEmpty) {
        parties.add("${lotsExpirant.length} lot(s) proche(s) de l'expiration");
      }
      if (produitsStockBas.isNotEmpty) {
        parties.add("${produitsStockBas.length} produit(s) en stock bas");
      }
    }
    if (inventairesAFaire.isNotEmpty) {
      parties.add("${inventairesAFaire.length} inventaire(s) à faire");
    }
    if (parties.isEmpty) {
      return null;
    }
    return ResumeNotification(
      titre: "Go MyStock : résumé du jour",
      corps: parties.join(" · "),
    );
  }
}
