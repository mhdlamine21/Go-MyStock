# Go MyStock

Application Android (avec aperçu Web) de gestion de stock et de ventes pour une petite boutique, pensée pour fonctionner **sans connexion internet**.

**Aperçu Web en ligne (déploiement continu depuis `develop`) :** https://go-mystock.vercel.app

Projet académique réalisé pour le cours de **développement mobile (Flutter)**, L3 Génie Logiciel, Université Iba Der Thiam de Thiès.

|            |                                             |
| ---------- | ------------------------------------------- |
| Binôme     | Mouhamadou Lamine Niang, El Hadji Malick Sy |
| Enseignant | M. Fallou Ndiaye                            |

## Contexte

Une boutique de quartier vend à des prix négociés, achète sa marchandise par lots dont le prix change, fait crédit à ses clients et n'a pas toujours du réseau. L'application permet au gérant de suivre son stock, ses ventes, ses dettes clients et son bénéfice, et à ses vendeurs de vendre vite sans voir les prix d'achat.

## Exigences du cours

| Exigence                                          | Comment le projet la couvre (ou la couvrira)                                               |
| ------------------------------------------------- | ------------------------------------------------------------------------------------------ |
| Flutter, Android                                  | Flutter 3 / Dart, cible Android                                                            |
| SQLite, 2 tables liées minimum, CRUD, persistance | Drift (SQLite) : produits, déclinaisons, lots, ventes, lignes de vente, clients, dettes... |
| Firebase ou REST                                  | Firestore : sauvegarde et restauration des données de la boutique                          |
| Authentification                                  | Firebase Auth, session gardée, écrans privés, rôles gérant et vendeur                      |
| Fonction native                                   | Caméra : scan de code-barres (`mobile_scanner`)                                            |
| Tableau de bord et recherche                      | Accueil « quoi faire aujourd'hui », recherche de produits                                  |
| Fonctionne hors ligne                             | Toutes les ventes sont écrites d'abord dans SQLite                                         |
| Bonus                                             | Courbes avec `fl_chart`                                                                    |

## Fonctionnalités

État réel à la date du dernier commit. Les éléments marqués « à faire » ne sont **pas** terminés.

- [x] Produits, lots, date de péremption, sortie FEFO
- [x] Vente rapide, modes de paiement, annulation par le gérant
- [x] Connexion par code PIN, rôles gérant, vendeur, magasinier
- [x] Alertes de stock bas et de péremption, accueil du jour
- [x] Rapports de ventes et de pertes, clôture de caisse
- [x] Import CSV des produits, scan de code-barres
- [x] Base locale SQLite (Drift) avec clés étrangères SQL actives et transactions atomiques vérifiées
- [x] Page de chargement responsive avec logo SVG, icônes Android (classique + adaptative) et splash natif
- [x] Prix de vente saisi librement, prix souhaité et prix minimum + historique des changements de prix
- [x] Synchronisation directe Firestore sans Cloud Functions (passerelle idempotente, règles de sécurité par boutique et par rôle)
- [x] Connexion Firebase Auth (e-mail / mot de passe, Google Sign-In, `WriteBatch` atomique gérant, seconde instance `FirebaseApp` pour créer un vendeur sans déconnecter le gérant)
- [x] Aperçu Web Chrome (Drift SQLite Wasm) et déploiement continu sur Vercel (GitHub Actions)
- [ ] Sauvegarde et restauration complète des collections Firestore (à faire)
- [ ] Achats, fournisseurs et prix de revient (à faire)
- [ ] Cahier de crédit des clients (à faire)
- [ ] Facture PDF (à faire)
- [ ] Courbes de prix et de bénéfices (à faire)
- [ ] Dépenses simples (à faire)

## Permissions Android

| Permission | Pourquoi                         | Si refusée                                 |
| ---------- | -------------------------------- | ------------------------------------------ |
| Caméra     | scanner un code-barres           | message clair, saisie du code au clavier   |
| Internet   | Firebase (connexion, sauvegarde) | l'application marche quand même hors ligne |

## Lancer le projet

Prérequis : Flutter stable (Dart 3.7 ou plus), Android Studio ou un téléphone Android en mode développeur.

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze --no-fatal-infos
flutter test
flutter run
```

Pour lancer l'application avec Firebase activé en local :

```bash
flutter run --dart-define-from-file=config/firebase/dev.json
```

Après un changement du schéma de base de données, désinstaller l'application du téléphone puis relancer.

### Configuration Firebase

Les vrais fichiers de configuration ne sont **pas** dans le dépôt (mots de passe et clés sensibles).

1. Créer un projet Firebase de test.
2. Copier `config/firebase/dev.exemple.json` en `config/firebase/dev.json` et le remplir.
3. Ajouter `google-services.json` dans `android/app/` (ignoré par Git).

Voir `config/firebase/LISEZMOI.md`.

### Construire l'APK

```bash
flutter build apk --split-per-abi
```

La clé de signature (`key.properties`, `*.jks`) reste hors du dépôt.

## Structure du code

```
lib/
  noyau/             types de base, base locale, sécurité, thème, composants
  fonctionnalites/   un dossier par fonction : domaine, donnees, presentation
test/                tests unitaires et de widgets
docs/decisions/      décisions d'architecture
```

Règle de couches : `presentation` → `domaine` ← `donnees`. Elle est vérifiée par `bash outils/verifier_couches.sh`.

## Bibliothèques

Riverpod (état), Drift (SQLite / Wasm sur Web), Firebase Auth, Google Sign-In et Cloud Firestore, mobile_scanner (caméra), file_picker (import CSV), fl_chart (courbes, à venir), pdf (factures, à venir).

## Tests et déploiement continu

`flutter test` lance les tests unitaires (calculs de stock, de coût, de vente, synchronisation Firestore, authentification) et les tests de widgets. L'intégration continue (GitHub Actions) exécute `outils/verifier_couches.sh`, `build_runner`, `flutter analyze --no-fatal-infos` et `flutter test` à chaque push et Pull Request.

Chaque fusion dans `develop` déclenche automatiquement le workflow `deploiement-vercel` qui compile la version Web (`flutter build web --release`) et met à jour https://go-mystock.vercel.app.

État actuel : **634 tests réussis**, 1 ignoré, **0 échec**.
