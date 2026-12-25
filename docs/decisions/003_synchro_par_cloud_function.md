# Décision 003 : écritures serveur par une seule Cloud Function

## Contexte

Les rôles ne doivent pas dépendre de ce que le téléphone affirme. Le prix d'achat doit rester invisible au vendeur. Une opération hors ligne peut arriver deux fois ou dans le désordre.

## Décision

- Le client n'écrit jamais dans Firestore : les règles refusent toute écriture. Il envoie ses opérations à `envoyerOperation` (région `europe-west1`, App Check obligatoire).
- Le serveur lit le rôle, la boutique, l'état du compte et la révocation de l'appareil dans `comptes/{uid}`. Rien de cela ne vient de la requête.
- Le serveur recalcule les totaux (lignes, remise, total) avec les mêmes règles d'arrondi que l'application et vérifie que les mouvements de stock correspondent aux quantités vendues.
- Idempotence : l'identifiant de l'opération est la clé du document `operations/{id}`. Une opération déjà reçue répond `deja_recue` sans rien écrire.
- Aucune validation ne dépend de l'ordre des opérations : une vente peut arriver avant la réception de son lot.
- Les prix d'achat vont dans `couts_lots`, lisible par le gérant et le magasinier seulement.
- Le journal de stock est écrit en création seule (`create`) : un mouvement existant ne peut jamais être écrasé.

## Côté application

- Le moteur de synchro envoie la file par lots de 50, une opération à la fois.
- Réponse `permission-denied`, `invalid-argument` ou `failed-precondition` : l'opération est bloquée tout de suite et visible du gérant.
- Réponse `unavailable`, `deadline-exceeded`, `internal` : nouvel essai après 30 s, 2 min, 10 min, puis blocage à la troisième.
- Réponse `unauthenticated` : arrêt sans compter d'échec, le compte doit se reconnecter.

## Limites assumées

- Le serveur ne vérifie pas que le lot vendu existe : il n'en dépend pas, pour tolérer le désordre. Un lot inconnu apparaîtra comme anomalie de stock.
- Il ne peut pas savoir si un lot vendu était expiré. Il vérifie seulement que la dérogation porte un motif et vient d'un gérant.
- Les règles Firestore et la fonction déployée n'ont pas été exécutées sur l'émulateur : à faire avant la première mise en ligne.
