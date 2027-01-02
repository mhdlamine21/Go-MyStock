# Lot 22 : notifications réelles en arrière-plan et suivi lu / non lu

## Ce que ça fait
- **Exécution même application fermée** : la tâche périodique `workmanager` (`tache_de_synchro_arriere_plan.dart`) appelle désormais `ServiceDeNotifications.verifierEtNotifier(...)` en plus de la sauvegarde cloud.
- **Aggravation détectée** : chaque lot expirant inclut son niveau (`J-30`, `J-7`, `expiré`) dans la signature de notification. Si la situation s'aggrave, l'utilisateur reçoit une nouvelle notification ; sinon, la même alerte ne revient plus.
- **Clic direct** (app fermée via `getNotificationAppLaunchDetails` ou ouverte via `onDidReceiveNotificationResponse`) : demande empreinte / visage ou code PIN si verrouillé, puis ouvre directement **Alertes**, **Cahier de crédit** ou **Inventaires**, et efface la notification.
- **Liste Alertes lu / non lu** : `ecran_d_alertes.dart` affiche le compteur d'alertes non lues, une pastille **Non lu** par ligne, le bouton **Tout marquer lu** et un bouton **Réessayer** en cas d'erreur. Les clés lues sont gardées localement dans `alertes_lues.json` (sans changement de schéma SQLite).
