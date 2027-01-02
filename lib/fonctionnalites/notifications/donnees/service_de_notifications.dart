import "package:drift/drift.dart";
import "package:flutter/foundation.dart";
import "package:flutter_local_notifications/flutter_local_notifications.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/credit/domaine/entites/client_credit.dart";
import "package:go_mystock/fonctionnalites/credit/donnees/depot_de_credit_local.dart";
import "package:go_mystock/fonctionnalites/notifications/domaine/services/resume_de_notifications.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/services/politique_peremption.dart";
import "package:go_mystock/fonctionnalites/tableau_de_bord/donnees/depot_de_situation_local.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";

// conserve la destination demandee par un clic sur une notification jusqu'au deverrouillage
final fournisseurNotificationEnAttente = StateProvider<CibleNotification?>((_) => null);

class ServiceDeNotifications {
  ServiceDeNotifications(this._base, this._horloge);

  final BaseLocale _base;
  final Horloge _horloge;
  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialise = false;
  void Function(CibleNotification cible)? _surClic;

  Future<void> initialiser({void Function(CibleNotification cible)? surClic}) async {
    if (surClic != null) {
      _surClic = surClic;
    }
    if (_initialise || kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return;
    }
    try {
      const parametres = InitializationSettings(
        android: AndroidInitializationSettings("@mipmap/ic_launcher"),
      );
      await _plugin.initialize(
        settings: parametres,
        onDidReceiveNotificationResponse: _gererClic,
      );
      await _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();

      // gere le demarrage a froid : l'app a ete ouverte en touchant une notification
      final lancement = await _plugin.getNotificationAppLaunchDetails();
      if (lancement != null && lancement.didNotificationLaunchApp) {
        final reponse = lancement.notificationResponse;
        if (reponse != null) {
          await _gererClic(reponse);
        }
      }
      _initialise = true;
    } on Object {
      // ignore hors Android ou sans plugin natif
    }
  }

  Future<void> _gererClic(NotificationResponse reponse) async {
    final id = reponse.id;
    if (id != null) {
      try {
        await _plugin.cancel(id: id);
      } on Object {
        // ignore hors appareil Android
      }
    }
    final cible = ResumeDeNotifications.analyserCible(reponse.payload);
    if (cible != null) {
      _surClic?.call(cible);
    }
  }

  Future<void> effacerNotification(CibleNotification cible) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return;
    }
    int id = 10;
    if (cible == CibleNotification.credit) {
      id = 20;
    } else if (cible == CibleNotification.inventaires) {
      id = 30;
    }
    try {
      await _plugin.cancel(id: id);
    } on Object {
      // ignore hors appareil Android
    }
  }

  Future<bool> estActivee(String boutiqueId) async {
    final ligne = await (_base.select(_base.reglagesDeBoutique)
          ..where((table) => table.boutiqueId.equals(boutiqueId)))
        .getSingleOrNull();
    return ligne?.notificationsActivees ?? true;
  }

  Future<void> definirActivee(String boutiqueId, bool active) async {
    final ligne = await (_base.select(_base.reglagesDeBoutique)
          ..where((table) => table.boutiqueId.equals(boutiqueId)))
        .getSingleOrNull();
    if (ligne != null) {
      await (_base.update(_base.reglagesDeBoutique)
            ..where((table) => table.boutiqueId.equals(boutiqueId)))
          .write(ReglagesDeBoutiqueCompanion(notificationsActivees: Value(active)));
      return;
    }
    await _base.into(_base.reglagesDeBoutique).insert(
          ReglagesDeBoutiqueCompanion.insert(
            boutiqueId: boutiqueId,
            delaiDInactiviteEnMinutes: 5,
            notificationsActivees: Value(active),
            modifieLe: _horloge.maintenant().toUtc(),
          ),
        );
  }

  Future<ResumeNotification?> verifierEtNotifier({
    required String boutiqueId,
    required String utilisateurId,
    required Role role,
    bool afficherSysteme = true,
  }) async {
    final reglages = await (_base.select(_base.reglagesDeBoutique)
          ..where((table) => table.boutiqueId.equals(boutiqueId)))
        .getSingleOrNull();
    if (reglages != null && !reglages.notificationsActivees) {
      return null;
    }
    final aujourdhui = _horloge.aujourdhui();
    final iso = aujourdhui.formaterIso();
    final signaturesVues = ResumeDeNotifications.lireSignaturesVues(
      reglages?.derniereNotificationJour,
    );

    final lotsExpirant = <String>[];
    final stockBas = <String>[];
    if (role != Role.vendeur) {
      final situation = await DepotDeSituationLocal(_base).lire(
        boutiqueId: boutiqueId,
        jour: aujourdhui,
      );
      for (final d in situation.declinaisons) {
        final seuil = d.seuilDAlerte;
        if (seuil != null && d.stockTotal.estPositive && d.stockTotal <= seuil) {
          stockBas.add(d.libelle);
        }
        for (final lot in d.lots) {
          if (!lot.stock.estPositive) {
            continue;
          }
          final statut = PolitiquePeremption.evaluer(
            datePeremption: lot.lot.datePeremption,
            aujourdhui: aujourdhui,
          );
          if (statut.niveau != NiveauPeremption.aucun &&
              statut.niveau != NiveauPeremption.jours60 &&
              statut.niveau != NiveauPeremption.jours90) {
            // inclut le niveau (J-30, J-7, expire) pour re-notifier en cas d'aggravation
            lotsExpirant.add("${d.libelle} (${lot.lot.numeroDeLot}) [${statut.niveau.name}]");
          }
        }
      }
    }

    final maintenant = _horloge.maintenant().toUtc();
    final finDuJour = DateTime.utc(maintenant.year, maintenant.month, maintenant.day, 23, 59);
    final plannings = await (_base.select(_base.planningsDInventaire)
          ..where(
            (table) =>
                table.boutiqueId.equals(boutiqueId) &
                table.actif.equals(true) &
                table.prochaineEcheance.isSmallerOrEqualValue(finDuJour),
          ))
        .get();
    final inventaires = <String>[];
    for (final p in plannings) {
      if (role == Role.vendeur) {
        if (p.assigneA == utilisateurId) {
          inventaires.add(p.titre);
        }
      } else if (p.assigneA == null || p.assigneA == utilisateurId || role == Role.gerant) {
        inventaires.add(p.titre);
      }
    }

    final dettesEnRetard = <String>[];
    final dettesProches = <String>[];
    if (role == Role.gerant) {
      final depotCredit = DepotDeCreditLocal(_base);
      final clients = await depotCredit.listerClients(boutiqueId);
      final limiteProche = maintenant.add(const Duration(days: 2));
      for (final client in clients) {
        final dettes = await depotCredit.listerDettesDuClient(client.id);
        for (final dette in dettes) {
          final echeance = dette.echeance;
          if (echeance == null || dette.statut == StatutDeDette.annulee) {
            continue;
          }
          final paiements = await depotCredit.listerPaiements(dette.id);
          final resumeDette = ResumeDette(dette: dette, client: client, paiements: paiements);
          if (resumeDette.estSoldee) {
            continue;
          }
          if (resumeDette.estEnRetard(maintenant)) {
            dettesEnRetard.add(client.nom);
          } else if (!echeance.isAfter(limiteProche)) {
            dettesProches.add(client.nom);
          }
        }
      }
    }

    final ciblees = ResumeDeNotifications.genererCiblees(
      role: role,
      lotsExpirant: lotsExpirant,
      produitsStockBas: stockBas,
      inventairesAFaire: inventaires,
      dettesEnRetard: dettesEnRetard,
      dettesProches: dettesProches,
    );
    // n'envoie jamais deux fois la meme notification deja vue/envoyee
    final nouvelles = [
      for (final notif in ciblees)
        if (!signaturesVues.contains(notif.signature)) notif,
    ];
    if (nouvelles.isEmpty) {
      return null;
    }

    final signaturesMaj = <String>{
      ...signaturesVues,
      for (final notif in nouvelles) notif.signature,
    };
    final valeurStockee = ResumeDeNotifications.encoderSignaturesVues(
      aujourdhuiIso: iso,
      signatures: signaturesMaj,
    );
    if (reglages != null) {
      await (_base.update(_base.reglagesDeBoutique)
            ..where((table) => table.boutiqueId.equals(boutiqueId)))
          .write(ReglagesDeBoutiqueCompanion(derniereNotificationJour: Value(valeurStockee)));
    }
    if (afficherSysteme && !kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        await initialiser();
        const details = NotificationDetails(
          android: AndroidNotificationDetails(
            "gomystock_resume_quotidien",
            "Résumé quotidien",
            channelDescription: "Alertes de stock, expiration, inventaire et crédit Lebalma",
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
            autoCancel: true,
          ),
        );
        for (final notif in nouvelles) {
          await _plugin.show(
            id: notif.id,
            title: notif.titre,
            body: notif.corps,
            notificationDetails: details,
            payload: notif.cible.name,
          );
        }
      } on Object {
        // ignore hors appareil Android
      }
    }
    final premiere = nouvelles.first;
    return ResumeNotification(titre: premiere.titre, corps: premiere.corps);
  }
}

final fournisseurServiceDeNotifications = Provider<ServiceDeNotifications>((ref) {
  return ServiceDeNotifications(
    ref.watch(fournisseurBaseLocale),
    ref.watch(fournisseurHorloge),
  );
});
