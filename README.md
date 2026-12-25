# Go MyStock

Application Android de gestion de stock et de ventes pour une petite boutique, pensée pour fonctionner **sans connexion internet**.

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
- [ ] Connexion Firebase Auth (à faire)
- [ ] Sauvegarde et restauration Firestore (à faire)
- [ ] Prix de vente saisi librement, prix souhaité et minimum (à faire)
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
flutter analyze
flutter test
flutter run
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

Riverpod (état), Drift (SQLite), Firebase Auth et Firestore, mobile_scanner (caméra), file_picker (import CSV), fl_chart (courbes, à venir), pdf (factures, à venir).

## Tests

`flutter test` lance les tests unitaires (calculs de stock, de coût, de vente) et quelques tests d'écran. L'intégration continue (GitHub Actions) lance `flutter analyze` et `flutter test` à chaque push.

État actuel : les clés étrangères SQL sont corrigées (`cles-etrangeres` fusionnée) et les 2 fichiers d'aide `*_test.dart` inutilisés ont été retirés — la suite `flutter test` passe avec **0 échec**.
