# Décision 008 : Prix rempli automatiquement par défaut

## Contexte
Auparavant, ajouter un article à la caisse laissait systématiquement le prix vide pour forcer le vendeur à le saisir (boutiques où chaque prix se négocie). Dans les commerces sans marchandage, devoir ouvrir la fenêtre et retaper le même prix pour chaque article ralentissait fortement la vente.

## Décision
- Ajout du réglage gérant **« Remplir le prix automatiquement »** dans les paramètres de boutique (`ReglagesDeBoutique.remplirPrixAutomatiquement`), **activé par défaut (`true`)**.
- **Activé** : le panier et la fenêtre proposent `prix souhaité × quantité`. Le vendeur n'est plus obligé d'ouvrir la fenêtre à l'ajout ; un toucher sur la ligne permet d'ajuster quantité ou prix. Changer la quantité recalcule le total, sauf si le vendeur a modifié le prix/total à la main.
- **Désactivé** : le prix reste vide à l'ajout et la fenêtre s'ouvre automatiquement, comme avant.

## Conséquences
- Les règles de **prix minimum** et d'**approbation du gérant** restent vérifiées dans le domaine (`EnregistrerVente`), quel que soit le réglage.
- Les tests dédiés à l'ancien mode obligatoire surchargent explicitement `fournisseurPrixAutomatique` à `false`.
