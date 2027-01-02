# Lot 18 : écran de vente Normal et Lebalma

## Ce que ça fait
L'écran de vente affiche dès l'ouverture une grille de produits (jamais vide tant que la boutique a des articles), filtrable par **Récents** (12 derniers vendus au plus), **Tous**, les **catégories** et la recherche. Chaque tuile affiche le nom, le prix, l'unité et le stock restant (« Reste X » ou « Épuisé »), sans aucun coût.

En haut de l'écran, deux gros boutons permettent de basculer entre **Normal** (par défaut) et **Lebalma** sans perdre le panier :
- **Normal** : le montant reçu doit couvrir le total, avec calcul de la monnaie à rendre. Aucune dette n'est possible.
- **Lebalma** : recherche d'un client existant (nom ou téléphone normalisé) ou création d'un nouveau client (les numéros identiques avec ou sans `+221` / espaces sont détectés pour éviter les doublons), affichage du solde dû et du plafond, cases à cocher des articles payés qui ajustent automatiquement le montant reçu (tout en restant modifiable), résumé clair « Payé X. Reste à payer Y. » avec badge sur chaque ligne, date d'échéance facultative au calendrier, et accès direct au cahier de crédit. Si tout est payé en Lebalma, aucune dette n'est créée.

## Fichiers principaux
- `lib/fonctionnalites/catalogue/domaine/entites/article_de_grille.dart` : modèle de tuile et logique pure de tri/filtrage (sans coût).
- `lib/fonctionnalites/catalogue/donnees/lecteur_grille_caisse.dart` : lecture des produits actifs, stocks non expirés et dernières ventes.
- `lib/fonctionnalites/ventes/presentation/composants_de_caisse.dart` : sélecteur `Normal` / `Lebalma` et tuile produit `TuileGrilleCaisse`.
- `lib/fonctionnalites/ventes/presentation/ecran_de_caisse.dart` : intégration complète de la grille, des modes et de la navigation vers le cahier de crédit.
- `lib/fonctionnalites/credit/presentation/feuille_encaissement_credit.dart` : encaissement Normal strict et encaissement Lebalma (client, doublon téléphone, cases cochées, échéance calendrier).
- `test/fonctionnalites/ventes/lot18_ecran_de_vente_test.dart` : tests unitaires et widgets de la grille et des deux modes.

## Règle principale
Un seul parcours d'encaissement passe par `EnregistrerVenteAvecCredit` (transaction atomique du lot 17), le mode **Normal** bloque tout reste à payer dès l'écran, et les coûts ne sont jamais lus ni affichés dans la grille de vente.
