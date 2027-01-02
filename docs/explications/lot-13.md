# Lot 13 : Notifications quotidiennes (`notifications`)

## Ce que ça fait
- Utilise `flutter_local_notifications` avec la permission Android 13+ (`POST_NOTIFICATIONS`).
- Envoie **au plus un résumé groupé par jour** (`derniere_notification_jour`).
- **Filtrage par rôle** :
  - **Gérant et magasinier** : lots proches de l'expiration, stock bas, inventaires à faire.
  - **Vendeur** : uniquement l'inventaire qui lui est confié.
- Désactivable à tout moment dans **Paramètres → Notifications quotidiennes**.

## Règle principale
La règle de filtrage par rôle et la limite quotidienne sont dans le domaine pur (`ResumeDeNotifications`).
