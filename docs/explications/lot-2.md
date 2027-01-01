# Lot 2 : Prix du gérant déjà rempli (`prix-par-defaut`)

## Ce que ça fait
Dans les paramètres de la boutique, le gérant dispose d'un interrupteur **« Remplir le prix automatiquement »**, **activé par défaut** :
- **Activé** : dès qu'un produit entre dans le panier, son prix souhaité est déjà rempli (`prix souhaité × quantité`). La fenêtre ne s'ouvre plus de force ; toucher la ligne l'ouvre pour modifier la quantité ou le prix.
- **Si la quantité change** : le total se recalcule automatiquement, sauf si le vendeur a modifié le prix ou le montant total à la main.
- **Désactivé** : le champ prix reste vide et la fenêtre s'ouvre automatiquement, pour les boutiques où l'on négocie chaque vente.

## Fichiers principaux
- `lib/noyau/donnees/tables/tables_parametres.dart` : colonne `remplirPrixAutomatiquement` (défaut `true`).
- `lib/fonctionnalites/configuration/` : `ParametresDeBoutique`, `DepotDeParametres`, `DepotDeParametresLocal`, `GererLesParametres`, `ControleurDesParametres`, `EcranDesParametres` et `ReglagePrixAutomatique` (`fournisseurPrixAutomatique`).
- `lib/fonctionnalites/authentification/presentation/controleur_de_connexion.dart` : chargement du réglage à l'ouverture de session.
- `lib/fonctionnalites/ventes/` : `LigneDePanier` (`prixModifieManuellement`), `Panier`, `ControleurDeCaisse`, `EcranDeCaisse`, `LigneDuPanierTuile`.
- `docs/decisions/008_prix_rempli_automatiquement.md` : trace du changement de règle.
- `test/fonctionnalites/ventes/lot2_prix_par_defaut_test.dart` : tests du mode activé/désactivé, recalcul, prix minimum.

## Règle principale
**Le confort d'affichage ne contourne jamais la sécurité.** Même quand le prix est rempli automatiquement, toute baisse sous le prix minimum exige toujours l'accord du gérant dans `EnregistrerVente`.
