# Go MyStock

Application mobile **Flutter** de gestion de stock et de caisse **hors ligne d'abord** (*offline-first*), pensée pour les boutiques et commerces du Sénégal (FCFA entiers, prix négocié, vente à crédit **Lebalma**, suivi des lots et des dates d'expiration, rôles **gérant / magasinier / vendeur**).

## Fonctionnalités principales
- **Connexion & sécurité** : création de boutique (hors ligne ou Firebase e-mail / Google), vérification par lien e-mail, code PIN chiffré localement (PBKDF2), **empreinte ou visage automatique**, verrouillage instantané à la sortie de l'écran (avec exemptions pour caméra, galerie, scanner, PDF, fichier, Google et empreinte) tout en **conservant le panier et l'écran** pour le même utilisateur.
- **Catalogue & stock** : produits à la pièce, au poids (`g`/`kg`/`t`), au liquide (`ml`/`cl`/`L`) ou en longueur (`cm`/`m`), catégories en liste, **photos locales facultatives** avec zoom, **emballages gros/détail** (`sac 25/50 kg`, `carton 6/12/24`, `bidon 5/20 L`, `rouleau 50 m`) avec **prix propre par emballage** et affichage type *« 12 sacs et 15 kg »*.
- **Lots, réception & QR codes** : numéro de lot automatique (`L-AAAAMMJJ-01`), dates d'expiration choisies au calendrier (complète ou mois/année), allocation FEFO, codes QR produit et par lot, étiquettes PDF **sans prix**.
- **Vente Normal & Lebalma** : grille de produits jamais vide (`Récents`, `Tous`, catégories), bascule **Normal / Lebalma** gardant le panier, prix libre avec code gérant sous le minimum, transaction **atomique** (vente + stock + client + dette), détection des doublons de téléphone (`+221` / espaces), paiement partiel par article, échéance au calendrier.
- **Cahier de crédit lié** : suivi du solde recalculé à partir des paiements immuables, **Facture PDF** mise à jour après chaque paiement (accents français embarqués), bouton **Vendre en Lebalma** depuis la fiche client, rappel poli prêt à coller dans **WhatsApp**.
- **Alertes & notifications** : notifications Android ciblées (Alertes / Crédit / Inventaires) même app fermée (`workmanager`), ouverture directe après déverrouillage, détection d'aggravation (`J-30 → J-7 → Expiré`), suivi **lu / non lu**.
- **Rapports, courbes & export Excel** : clôture de caisse, journal d'activité, boutique de démonstration séparée, courbes `fl_chart` avec filtres de période (`7 j`, `30 j`, `Tout`), **export Excel `.xlsx` filtré** multi-feuilles réservé au gérant (avec neutralisation des formules `=`, `+`, `-`, `@`).
- **Sauvegarde & synchronisation** : 21 collections métier sauvegardées/restaurées dans Firestore (sans PIN, sans biométrie, sans photo locale ; `couts_lots` strictement interdit au vendeur ; aucune donnée locale plus récente ou non envoyée n'est écrasée).

## Architecture
Clean Architecture simplifiée par fonctionnalité, vérifiée automatiquement par `outils/verifier_couches.sh` :
- **`domaine/`** : règles métier pures (zéro import Flutter, Drift ou Firebase).
- **`donnees/`** : base locale SQLite/Drift, dépôts, sauvegarde Firestore, générateurs PDF/XLSX.
- **`presentation/`** : écrans Flutter, contrôleurs Riverpod, composants accessibles.

## Lancement et compilation
### Prérequis
- Flutter SDK ≥ 3.29 (testé avec Flutter 3.47.6 / Dart 3.13.5)
- Android SDK 37 (pour `flutter_local_notifications`)
- Fichiers secrets locaux (ignorés par Git) :
  - `config/firebase/dev.json` (copié depuis `config/firebase/dev.exemple.json`)
  - `android/app/google-services.json` (pour activer Firebase Auth / Firestore sur Android)
  - `android/key.properties` (optionnel, copié depuis `android/key.properties.exemple`, pour signer la release)

### Commandes
```powershell
flutter pub get
dart run build_runner build
flutter analyze --no-fatal-infos
flutter test
# APK release découpé par architecture (production)
flutter build apk --split-per-abi --dart-define-from-file=config/firebase/dev.json
```

### Vérification des couches (CI)
```bash
bash outils/verifier_couches.sh
```

## Permissions Android (`AndroidManifest.xml`)
| Permission | Raison |
|---|---|
| `INTERNET` | Synchronisation et sauvegarde cloud Firebase (l'application reste utilisable hors ligne). |
| `CAMERA` | Scan des codes-barres / QR codes produits et lots, et prise de photo produit facultative. |
| `USE_BIOMETRIC` | Déverrouillage rapide par empreinte digitale ou visage (le code PIN reste toujours possible). |
| `POST_NOTIFICATIONS` | Alertes quotidiennes groupées (stock bas, expirations, inventaires, échéances Lebalma) sur Android 13+. |

## Captures d'écran
*(À ajouter avant le rendu final : Écran de connexion, Vente Normal / Lebalma, Grille produit, Cahier de crédit, Facture PDF, Courbes, Export Excel.)*

## Parties volontairement inachevées
- **Écrans `achats` et `depenses`** : les règles et calculs de domaine (`gestionnaire_d_achats.dart`, `gestionnaire_de_depenses.dart`) sont présents et testés, mais les tables SQLite et les écrans sont reportés après l'examen pour préserver la stabilité du schéma.
- **Sauvegarde en ligne des photos produits** : les photos restent stockées localement sur le téléphone (redimensionnées `800 × 800`) pour garder l'app légère, hors ligne et sans coût de stockage cloud.
- **Migrations de schéma Drift** : `schemaVersion` vaut `1` tant que l'application n'est pas publiée sur le store (réinstallation recommandée en cas de changement de schéma).

## Sécurité
- **Aucun secret dans Git** : `config/firebase/dev.json`, `android/app/google-services.json`, `android/key.properties`, `*.jks`, `*.keystore` sont ignorés dans `.gitignore`.
- **Codes secrets** : jamais envoyés sur Firestore, stockés localement sous forme d'empreinte PBKDF2 salée.
- **Rôles et coûts** : droits vérifiés dans le **domaine** et dans `firestore.rules`. Le **vendeur** ne voit ni ne reçoit jamais `couts_lots` ni les courbes/rapports de marge.
- **Sauvegarde Android désactivée** : `android:allowBackup="false"`.
- **Protection Excel** : les textes commençant par `=`, `+`, `-` ou `@` sont neutralisés en texte (`'`).

## Bibliothèques réutilisées
`flutter_riverpod`, `drift` / `drift_flutter`, `uuid`, `crypto`, `firebase_core`, `firebase_auth`, `cloud_firestore`, `google_sign_in`, `connectivity_plus`, `flutter_svg`, `file_picker`, `mobile_scanner`, `workmanager`, `pdf`, `printing`, `local_auth`, `flutter_local_notifications`, `fl_chart`, `image_picker`, `path_provider`, `archive`.

*(Note sur l'export Excel : le paquet `excel` entre en conflit avec `pdf ^3.14.0` à cause de la version de `xml` ; le fichier `.xlsx` multi-feuilles est donc généré au format OOXML standard à l'aide de `archive` déjà présent dans le projet.)*

## Aide utilisée
Ce projet a été développé avec l'appui d'un assistant IA pour accélérer la rédaction de code, la vérification des tests et la documentation. Chaque lot a été découpé, relu, testé automatiquement et documenté dans `docs/explications/lot-*.md` pour être expliqué à l'oral.

## Contributions (`git shortlog -sn --all`)
- **Mouhamadou Lamine Niang** : 110 commits (catalogue, caisse prix libre, unités/emballages, Lebalma, cahier lié, PDF, QR, biométrie, notifications, courbes, photos, sauvegarde complète, verrouillage, export Excel, finitions et rendu).
- **El Hadji (`elmalick25`)** : 36 commits (authentification Firebase, règles Firestore, crédit initial, synchronisation, CI et relectures de pull requests).
