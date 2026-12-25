# Décision 002 : PIN local haché avec PBKDF2

## Contexte

Le vendeur se reconnecte plusieurs fois par jour : un mot de passe complet est trop lent. Un PIN de 4 à 6 chiffres n'a que 10 000 à 1 000 000 de valeurs, donc aucun hachage ne le protège d'une attaque hors ligne si la base est volée.

## Décision

- Le PIN ne quitte jamais l'appareil : l'empreinte est dans `credentiels_locaux`, table jamais synchronisée.
- Empreinte PBKDF2-HMAC-SHA256, sel aléatoire de 16 octets, 10 000 itérations, stockées avec le credentiel pour pouvoir les augmenter plus tard sans casser les anciens codes.
- Protection réelle : verrouillage après 5 échecs consécutifs (30 s, puis le délai double jusqu'à 15 min) et PIN trop simples refusés (0000, 1234, 4321).
- Les actions sensibles (annuler une vente, vendre un lot expiré, gérer les utilisateurs, voir les marges) redemandent le PIN d'un gérant.
- Comparaison en temps constant.

## Limites assumées

- Si le téléphone est rooté et la base copiée, un PIN de 4 chiffres tombe en quelques secondes. La parade est le chiffrement de la base locale (option à trancher) et la révocation de l'appareil par le gérant côté serveur.
- Le compteur d'échecs est local : un attaquant qui efface les données de l'application les remet à zéro, mais perd aussi toutes les données non synchronisées.
- 10 000 itérations est un compromis pour les téléphones d'entrée de gamme (Dart pur). À mesurer sur un petit téléphone avant la publication.
