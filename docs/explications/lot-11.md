# Lot 11 : Inventaires programmés (`inventaires`)

## Ce que ça fait
- Ajoute l'écran **Gestion des inventaires** accessible depuis le menu :
  - **Programmation** (gérant uniquement) : fréquence (**chaque jour, semaine, mois ou année**), employé assigné (ou toute l'équipe), date de début choisie au calendrier.
  - **Vérification / comptage** (`EcranDeComptage`) : chaque produit/lot affiche sa **quantité attendue** ; l'utilisateur coche **Conforme** ou saisit la **quantité trouvée**. Les écarts (**Manquant** / **En trop**) sont signalés en direct.
  - **Validation du stock** : tant que le gérant n'a pas validé, **le stock ne bouge pas**. Quand le gérant touche **Valider et corriger**, l'application réutilise le cas d'usage existant `EnregistrerInventaire` (mouvements d'ajustement signés et immuables).
  - **Historique** : affiche date, heure, personne, produits vérifiés, manquants, en trop et statut (*À valider* / *Validé*).

## Règle principale
**Seul le gérant peut programmer une vérification ou valider la correction du stock.** Ces deux droits sont vérifiés dans `DepotDInventairesLocal` (et pas seulement cachés à l'écran).

## Fichiers principaux
- `lib/noyau/donnees/tables/tables_inventaires.dart` : tables `PlanningsDInventaire`, `SessionsDInventaire`, `LignesDInventaire`.
- `lib/fonctionnalites/inventaire/domaine/entites/inventaire_programme.dart` : fréquences, calcul de prochaine échéance, comptage des écarts.
- `lib/fonctionnalites/inventaire/donnees/depot_d_inventaires_local.dart` : stockage, contrôle du rôle `gerant` et appel à `EnregistrerInventaire`.
- `lib/fonctionnalites/inventaire/presentation/ecran_de_comptage.dart` et `ecran_gestion_inventaires.dart`.
- `test/fonctionnalites/inventaire/lot11_inventaires_test.dart`.
