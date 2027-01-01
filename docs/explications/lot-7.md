# Lot 7 : Journal d'activité (`journal`)

## Ce que ça fait
- Ajoute un écran **Journal d'activité** réservé au gérant, accessible depuis le menu.
- Rassemble six types d'actions déjà enregistrées dans la base locale (aucune nouvelle table, aucune migration) :
  1. **Produit ajouté**
  2. **Prix changé**
  3. **Entrée de stock**
  4. **Vente** (validée ou annulée)
  5. **Perte** (perte, casse ou don)
  6. **Paiement** (remboursement de dette client)
- Permet de filtrer par **période** (Tout, Jour, 7 jours, 30 jours), **type d'action**, et **personne**.

## Fichiers principaux
- `lib/fonctionnalites/journal/domaine/entites/entree_de_journal.dart` : modèle `EntreeDeJournal`, `TypeDEntreeJournal`, `FiltreDeJournal` et logique de filtrage/tri pure.
- `lib/fonctionnalites/journal/donnees/lecteur_de_journal.dart` : lecture des tables Drift existantes et refus explicite si le rôle n'est pas `gerant`.
- `lib/fonctionnalites/journal/presentation/ecran_du_journal.dart` : écran avec les trois filtres et affichage clair des entrées.
- `lib/fonctionnalites/menu/presentation/ecran_menu.dart` : lien « Journal d'activité » affiché uniquement pour le gérant.
- `test/fonctionnalites/journal/lot7_journal_test.dart` : vérifie les droits, les 6 types et les 3 filtres.

## Règle principale
**Le journal est strictement réservé au gérant.** La vérification est faite dans `LecteurDeJournal.lire` (renvoie `null` pour vendeur et magasinier), pas seulement dans l'écran.

## Limite connue
Les tables `produits` et `historique_prix` ne stockent pas l'auteur (`utilisateurId`) dans le schéma actuel : ces entrées affichent donc « Non renseigné » pour la personne.
