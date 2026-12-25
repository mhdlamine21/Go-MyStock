# Décision 001 : Drift et SQLite comme source de vérité locale

## Contexte
L'application doit fonctionner sans réseau. Firestore sert de point de rendez-vous, pas de base de travail.

## Décision
- Toutes les lectures et écritures de l'interface passent par la base Drift locale.
- La persistance hors ligne native de Firestore est désactivée.
- Une écriture métier (mouvements de stock) et son opération de synchronisation sont enregistrées dans **la même transaction**.
- Le stock n'est jamais une colonne : il est la somme des mouvements (requête d'agrégation).
- Les dates sont stockées en texte ISO 8601 UTC (`store_date_time_values_as_text`), les dates de péremption en `AAAA-MM-JJ`.
- Les clés étrangères sont activées à l'ouverture (`PRAGMA foreign_keys = ON`).
- Le prix d'achat vit dans la table `couts_lots`, séparée, pour pouvoir être synchronisé vers une collection protégée.

## Conséquences
- Une vente est tout ou rien : aucun état intermédiaire visible après un plantage.
- Rejouer une opération (même identifiant) ne change rien.
- Le chiffrement de la base (SQLCipher) reste une option à décider avant la publication.
- Les migrations seront écrites par étapes dès la première version publiée (`schemaVersion` = 1 aujourd'hui).
