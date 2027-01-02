import "package:meta/meta.dart";

import "package:go_mystock/noyau/securite/role.dart";

enum CibleNotification { alertes, credit, inventaires }

@immutable
final class ResumeNotification {
  const ResumeNotification({required this.titre, required this.corps});

  final String titre;
  final String corps;
}

@immutable
final class NotificationCiblee {
  const NotificationCiblee({
    required this.id,
    required this.cible,
    required this.titre,
    required this.corps,
    required this.signature,
  });

  final int id;
  final CibleNotification cible;
  final String titre;
  final String corps;
  final String signature;
}

abstract final class ResumeDeNotifications {
  // au plus un resume par jour (compatibilite avec l'ancien format "AAAA-MM-JJ" ou "AAAA-MM-JJ|...")
  static bool doitEnvoyerAujourdhui({
    required String? dernierJour,
    required String aujourdhuiIso,
  }) {
    if (dernierJour == null || dernierJour.isEmpty) {
      return true;
    }
    final jour = dernierJour.split("|").first;
    return jour != aujourdhuiIso;
  }

  static CibleNotification? analyserCible(String? payload) {
    if (payload == null) {
      return null;
    }
    for (final cible in CibleNotification.values) {
      if (cible.name == payload) {
        return cible;
      }
    }
    return null;
  }

  static Set<String> lireSignaturesVues(String? stockee) {
    if (stockee == null || !stockee.contains("|")) {
      return <String>{};
    }
    final partie = stockee.substring(stockee.indexOf("|") + 1).trim();
    if (partie.isEmpty) {
      return <String>{};
    }
    return partie.split(";").where((element) => element.isNotEmpty).toSet();
  }

  static String encoderSignaturesVues({
    required String aujourdhuiIso,
    required Set<String> signatures,
  }) {
    final triees = signatures.toList()..sort();
    // garde un nombre raisonnable de signatures recentes
    var limitees = triees;
    if (triees.length > 20) {
      limitees = triees.sublist(triees.length - 20);
    }
    return "$aujourdhuiIso|${limitees.join(";")}";
  }

  static String _signaturePour(CibleNotification cible, List<String> elements) {
    final propres = List<String>.from(elements)..sort();
    final contenu = propres.join(",");
    // empreinte simple deterministe sans caractere separateur
    var hash = 0;
    for (final code in contenu.codeUnits) {
      hash = (hash * 31 + code) & 0x7fffffff;
    }
    return "${cible.name}:$hash:${propres.length}";
  }

  // genere une notification par domaine pour que le clic ouvre directement le bon ecran
  static List<NotificationCiblee> genererCiblees({
    required Role role,
    required List<String> lotsExpirant,
    required List<String> produitsStockBas,
    required List<String> inventairesAFaire,
    List<String> dettesEnRetard = const [],
    List<String> dettesProches = const [],
  }) {
    final liste = <NotificationCiblee>[];

    if (role != Role.vendeur) {
      final partiesStock = <String>[];
      final elementsStock = <String>[];
      if (lotsExpirant.isNotEmpty) {
        partiesStock.add("${lotsExpirant.length} lot(s) proche(s) de l'expiration");
        elementsStock.addAll([for (final lot in lotsExpirant) "exp:$lot"]);
      }
      if (produitsStockBas.isNotEmpty) {
        partiesStock.add("${produitsStockBas.length} produit(s) en stock bas");
        elementsStock.addAll([for (final produit in produitsStockBas) "bas:$produit"]);
      }
      if (partiesStock.isNotEmpty) {
        liste.add(
          NotificationCiblee(
            id: 10,
            cible: CibleNotification.alertes,
            titre: "Go MyStock : alerte de stock",
            corps: "${partiesStock.join(" · ")}. Touchez pour vérifier.",
            signature: _signaturePour(CibleNotification.alertes, elementsStock),
          ),
        );
      }
    }

    if (role == Role.gerant) {
      final partiesCredit = <String>[];
      final elementsCredit = <String>[];
      if (dettesEnRetard.isNotEmpty) {
        partiesCredit.add("${dettesEnRetard.length} dette(s) en retard");
        elementsCredit.addAll([for (final client in dettesEnRetard) "ret:$client"]);
      }
      if (dettesProches.isNotEmpty) {
        partiesCredit.add("${dettesProches.length} échéance(s) Lebalma proche(s)");
        elementsCredit.addAll([for (final client in dettesProches) "pro:$client"]);
      }
      if (partiesCredit.isNotEmpty) {
        liste.add(
          NotificationCiblee(
            id: 20,
            cible: CibleNotification.credit,
            titre: "Go MyStock : échéances Lebalma",
            corps: "${partiesCredit.join(" · ")}. Touchez pour ouvrir le cahier.",
            signature: _signaturePour(CibleNotification.credit, elementsCredit),
          ),
        );
      }
    }

    if (inventairesAFaire.isNotEmpty) {
      liste.add(
        NotificationCiblee(
          id: 30,
          cible: CibleNotification.inventaires,
          titre: "Go MyStock : inventaire à faire",
          corps: "${inventairesAFaire.length} inventaire(s) prévu(s). Touchez pour compter.",
          signature: _signaturePour(CibleNotification.inventaires, inventairesAFaire),
        ),
      );
    }

    return liste;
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
