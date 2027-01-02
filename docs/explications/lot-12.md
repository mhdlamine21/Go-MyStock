# Lot 12 : Empreinte ou visage (`biometrie`)

## Ce que ça fait
- Ajoute le déverrouillage par **empreinte ou visage** via `local_auth`, activable **par utilisateur** dans le menu.
- **Le code secret reste toujours le secours** : si le capteur échoue, est annulé ou n'est pas disponible, l'utilisateur entre son code PIN normalement.
- Réglages Android ajoutés :
  - Permission `android.permission.USE_BIOMETRIC` dans `AndroidManifest.xml`.
  - `MainActivity` hérite de `FlutterFragmentActivity` (exigé par `local_auth`).

## Règle principale
Le réglage est stocké localement par utilisateur (`longueurs_de_pin.biometrie_activee`), jamais envoyé au serveur.
