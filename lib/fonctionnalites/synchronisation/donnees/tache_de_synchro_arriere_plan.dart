import "package:cloud_firestore/cloud_firestore.dart";
import "package:firebase_auth/firebase_auth.dart";
import "package:flutter/foundation.dart";
import "package:flutter/widgets.dart";
import "package:workmanager/workmanager.dart";

import "package:go_mystock/fonctionnalites/notifications/donnees/service_de_notifications.dart";
import "package:go_mystock/fonctionnalites/synchronisation/donnees/chargeur_sauvegarde_locale.dart";
import "package:go_mystock/fonctionnalites/synchronisation/donnees/sauvegarde_et_restauration_firestore.dart";
import "package:go_mystock/noyau/configuration/configuration_firebase.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/donnees/ouverture_base.dart";
import "package:go_mystock/noyau/injection/initialisation_firebase.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";

const String NOM_TACHE_SYNCHRO_FOND = "gomystock.synchro_periodique";

// execute par Android en arriere-plan (toutes les 15 minutes au mieux)
@pragma("vm:entry-point")
void repartiteurDeSynchro() {
  Workmanager().executeTask((nomDeTache, donnees) async {
    if (nomDeTache != NOM_TACHE_SYNCHRO_FOND) {
      return true;
    }
    try {
      WidgetsFlutterBinding.ensureInitialized();
      final etat = await initialiserFirebase(ConfigurationFirebase.depuisLEnvironnement());
      if (!etat.estPret) {
        return true;
      }
      final utilisateur = FirebaseAuth.instance.currentUser;
      if (utilisateur == null) {
        return true;
      }
      final firestore = FirebaseFirestore.instance;
      final capture = await firestore.collection("comptes").doc(utilisateur.uid).get();
      final compte = capture.data();
      if (compte == null || compte["estActif"] != true) {
        return true;
      }
      final boutiqueId = compte["boutiqueId"] as String?;
      final roleBrut = compte["role"] as String?;
      final role = _lireRole(roleBrut);
      if (boutiqueId == null || boutiqueId.isEmpty || role == null) {
        return true;
      }
      final base = BaseLocale(ouvrirBaseLocale());
      try {
        final chargeur = ChargeurSauvegardeLocale(base);
        final sauvegarde = ServiceSauvegardeEtRestaurationFirestore(
          StockageCloudFirestore(firestore),
        );
        final extrait = await chargeur.extraire(boutiqueId: boutiqueId, role: role);
        await sauvegarde.sauvegarder(
          boutiqueId: boutiqueId,
          role: role,
          donnees: extrait,
        );
        // verifie aussi les alertes meme quand l'application est fermee
        await ServiceDeNotifications(base, HorlogeSysteme()).verifierEtNotifier(
          boutiqueId: boutiqueId,
          utilisateurId: utilisateur.uid,
          role: role,
        );
      } finally {
        await base.close();
      }
      return true;
    } on Object catch (erreur) {
      debugPrint("synchro arriere-plan ignoree : $erreur");
      return true;
    }
  });
}

Future<void> planifierSynchroArrierePlan() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
    return;
  }
  try {
    await Workmanager().initialize(repartiteurDeSynchro);
    await Workmanager().registerPeriodicTask(
      NOM_TACHE_SYNCHRO_FOND,
      NOM_TACHE_SYNCHRO_FOND,
      // minimum autorise par Android WorkManager
      frequency: const Duration(minutes: 15),
      constraints: Constraints(networkType: NetworkType.connected),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
    );
  } on Object catch (erreur) {
    debugPrint("planification workmanager ignoree : $erreur");
  }
}

Role? _lireRole(String? valeur) {
  for (final role in Role.values) {
    if (role.name == valeur) {
      return role;
    }
  }
  return null;
}
