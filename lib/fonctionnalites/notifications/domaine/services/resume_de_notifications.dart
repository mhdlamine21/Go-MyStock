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

  // gerant et magasinier recoivent stock/expirations ; gerant recoit aussi les echeances credit ;
  // le vendeur ne recoit que son inventaire
  static ResumeNotification? generer({
    required Role role,
    required List<String> lotsExpirant,
    required List<String> produitsStockBas,
    required List<String> inventairesAFaire,
    List<String> dettesEnRetard = const [],
    List<String> dettesProches = const [],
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
    if (role == Role.gerant) {
      if (dettesEnRetard.isNotEmpty) {
        parties.add("${dettesEnRetard.length} dette(s) en retard");
      }
      if (dettesProches.isNotEmpty) {
        parties.add("${dettesProches.length} échéance(s) Lebalma proche(s)");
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
