# Lot 9 : Sauvegarde et synchronisation automatique (`synchro-auto`)

## Ce que ça fait
- **Branche `ServiceSauvegardeEtRestaurationFirestore`** qui n'était appelée nulle part :
  - Extraction et restauration complète de la base locale (`produits`, `declinaisons`, `lots`, `coutsLots`, `ventes`, `clients`, `dettes`, `paiementsDette`) via `ChargeurSauvegardeLocale`.
  - Sur un téléphone neuf (base locale vide), la restauration se lance automatiquement lors de la synchronisation.
  - Bouton **Restaurer** (avec confirmation) disponible dans la carte de synchronisation du menu.
- **Synchronisation automatique** :
  - À l'ouverture de l'application et de la session (`DeclencheurDeSynchro`).
  - Au retour du réseau (`connectivity_plus`) et au retour au premier plan.
  - En arrière-plan sur Android grâce à **`workmanager`** (environ toutes les **15 minutes**, minimum autorisé par Android, uniquement quand un réseau est disponible).
- **Statut simple et clair** :
  - **« Sauvegardé à 14 h 05 »** quand tout est envoyé.
  - **« En attente de connexion »** hors ligne.
  - Nombre d'opérations en attente ou bloquées toujours affiché.

## Règle principale
**Le vendeur ne reçoit et n'envoie jamais les coûts d'achat (`couts_lots`).** Le contrôle est appliqué trois fois :
1. Dans `ChargeurSauvegardeLocale` (`extraire` et `appliquer`).
2. Dans `ServiceSauvegardeEtRestaurationFirestore` (`sauvegarder` et `restaurer`).
3. Dans `firestore.rules` (`allow read, create, update: if aLeRole(boutiqueId, ['gerant', 'magasinier'])`).

## Règles Firestore à republier dans la console Firebase
Copier intégralement le fichier `firestore.rules` du dépôt dans **Firebase Console → Cloud Firestore → Règles → Publier**. Collections concernées :
- `comptes/{uid}` et `boutiques/{boutiqueId}` (création atomique gérant + boutique)
- `produits`, `declinaisons`, `lots` (lecture membres, écriture gérant / magasinier)
- `couts_lots` (lecture et écriture strictement gérant / magasinier)
- `ventes` (lecture et création membres, mise à jour gérant)
- `clients` (lecture et création membres, mise à jour gérant / vendeur)
- `dettes` (lecture et création membres, mise à jour gérant)
- `paiements_dette` (lecture et création membres, **immuable** : aucune modification)
- `operations` (idempotence par `operationId`)
