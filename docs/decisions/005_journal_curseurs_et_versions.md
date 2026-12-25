# Décision 005 : lecture du journal par curseurs et résolution des conflits

## Contexte

Plusieurs téléphones écrivent hors ligne dans la même boutique (voir 003). Il faut que chacun
retrouve le même état sans serveur de fusion et sans jamais perdre une vente ou un mouvement de stock.

## Décision

- **Écriture** : une opération locale est écrite dans la même transaction que ses données (boîte
  d'envoi). Types : mouvements de stock, vente, réception, produit, annulation de vente, utilisateur,
  paramètres. L'identifiant de l'opération sert de clé d'idempotence.
- **Lecture** : le catalogue (`lireLeCatalogue`) et le journal (`lireLeJournal`, une ressource par
  appel : lots, coûts, mouvements, ventes, utilisateurs, réglages) sont rendus par pages triées sur
  `recuLe`, l'heure du serveur. Le curseur est inclusif : un document au bord d'une page peut revenir
  et le client l'ignore.
- **Conflits** : le journal (mouvements, ventes) est immuable, donc sans conflit, le stock se
  recalcule. Pour les données modifiables (produits, déclinaisons, comptes, nom de la boutique) la
  version la plus récente gagne sur `modifieLe`, des deux côtés.
- **Cas particuliers** : une vente ne passe que de validée à annulée, jamais l'inverse. Un archivage
  de produit n'est pas annulé par une modification plus ancienne.
- **Doublons de code-barres** : détectés à l'affichage (tâche du tableau de bord), jamais fusionnés
  ni bloqués par le serveur.
- **Délai de verrouillage** : propre à chaque téléphone, jamais envoyé.

## Conséquences

- Une mauvaise horloge de téléphone peut faire gagner une vieille modification : le serveur refuse les
  dates plus de 5 minutes dans le futur, mais pas les dates anciennes.
- Deux téléphones qui annulent la même vente hors ligne remettent le stock deux fois en local sur le
  second ; le serveur n'applique que la première.
- Les opérations trop grosses sont refusées (listes de 400 éléments, 450 écritures).
