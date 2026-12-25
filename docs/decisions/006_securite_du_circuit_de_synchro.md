# Décision 006 : sécurité du circuit de synchro

## Contexte

Audit de fin de semaine 4 sur les fonctions serveur, les règles Firestore et l'identité (voir 003 et
004). Relecture manuelle, pas encore de test sur un vrai serveur ni sur l'émulateur.

## Constats corrigés

- Code d'invitation à 8 chiffres sans limite d'essais : 5 essais par téléphone et par fenêtre de
  15 minutes, comptés avant la vérification (`reserverUnEssai`), remis à zéro par un code juste.
- Un appareil gérant invité pouvait révoquer le propriétaire : refusé.
- Listes envoyées sans taille maximale, opération trop grosse en erreur technique réessayée sans fin :
  listes limitées à 400 éléments, opération refusée si plus de 450 écritures.
- Remise au-dessus de 10 % : le plafond n'existait que dans l'application. Le serveur exige maintenant
  un approbateur pour un appareil vendeur ou magasinier, et le garde (`remiseApprouveePar`).

## Limites assumées

- Le serveur ne peut pas prouver que l'approbateur est un gérant : les utilisateurs locaux ne sont pas
  authentifiés côté serveur (voir 004).
- Un script qui change sans cesse de compte anonyme contourne la limite d'essais : App Check et les
  quotas Firebase doivent compléter, à vérifier avec le vrai projet.
- Tout compte courriel non anonyme peut ouvrir une boutique, sans vérification du courriel.
- Un code d'invitation reste consommé si le serveur échoue juste après sa validation.
- Règles Firestore et adaptateurs : tests d'émulateur écrits, jamais exécutés.

## À refaire

Audit de fin de semaine 6 puis de semaine 8 avec un score de 90 ou plus avant publication.
