# Lot 4 : Stock et lots (`stock-lots`)

## Ce que ça fait
- **Fiche produit** :
  - case **« Ce produit a une date d'expiration »** → date obligatoire à chaque réception (contrôlée aussi dans le domaine `RecevoirMarchandise`),
  - **liste des lots en stock** : reste, date d'entrée, date d'expiration, coût (uniquement pour les rôles autorisés à voir les prix d'achat). Les lots sont triés par expiration la plus proche ; le premier lot valide est marqué **« À vendre d'abord »**.
  - Tout lot expiré affiche le badge **« Expiré »** et un bouton **« Retirer »** qui le déclare en perte (`motif: "Périmé"`).
- **Écran de stock** : un stock négatif affiche **« À vérifier »** avec un bouton direct **« Inventaire »**.
- **Caisse** :
  - quand un gérant encaisse au-delà du stock disponible, une fenêtre de confirmation s'ouvre (« Annuler » / « Vendre quand même »),
  - le bouton de prix du panier convertit et affiche le prix dans l'unité choisie (ex. `600 000 FCFA / t`).

## Fichiers principaux
- `lib/fonctionnalites/stock/domaine/services/tri_des_lots.dart` : tri FEFO et identification du lot prioritaire.
- `lib/noyau/donnees/tables/tables_reglage_vente.dart`, `reglage_de_vente.dart`, `depot_de_reglages_de_vente.dart`, `depot_de_catalogue_local.dart` : option `aDateExpiration`.
- `lib/fonctionnalites/reception/domaine/entites/ligne_de_reception.dart` & `recevoir_marchandise.dart` : validation domaine `dateExpirationObligatoire`.
- `lib/fonctionnalites/catalogue/presentation/liste_des_lots.dart`, `formulaire_de_produit.dart`, `feuille_de_reception.dart`, `ecran_de_stock.dart`.
- `lib/fonctionnalites/reception/presentation/feuille_de_ligne_de_livraison.dart`.
- `lib/fonctionnalites/ventes/presentation/bouton_de_prix.dart` & `ecran_de_caisse.dart`.
- `test/fonctionnalites/stock/lot4_stock_lots_test.dart`.

## Règle principale
**Priorité FEFO (First Expired, First Out) et traçabilité.** Le lot le plus proche de l'expiration est vendu en premier, un produit périssable ne peut pas entrer sans date d'expiration, et le vendeur ne voit jamais le coût d'un lot.
