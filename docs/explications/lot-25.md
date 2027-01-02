# Lot 25 : export Excel filtré (gérant uniquement)

## Ce que ça fait
Depuis **Menu → Exporter en Excel** (visible et autorisé uniquement pour le **gérant**), l'utilisateur peut choisir :
- **Les types de données** (une feuille Excel par type) : produits ajoutés, entrées de stock, changements de prix, ventes, bénéfices, pertes, dettes Lebalma, paiements de dettes, inventaires.
- **Les filtres** : période au calendrier, personne, catégorie, client.

Le fichier `.xlsx` généré contient **uniquement** les données filtrées, avec :
- le **titre** et le **rappel des filtres** en haut de chaque feuille,
- des **en-têtes en gras**,
- des **nombres** et des **dates** au format Excel natif (`dd/mm/yyyy`),
- une ligne **`TOTAL`** en gras en bas de chaque feuille,
- la **protection contre l'injection de formules** : tout texte commençant par `=`, `+`, `-` ou `@` est préfixé par `'` et stocké en `inlineStr`.

L'enregistrement passe par `GardeVerrouillage.executer(...)` pour éviter le verrouillage automatique pendant le sélecteur de fichiers.

## Choix technique : `archive` au lieu du paquet `excel`
Le paquet `excel` sur pub.dev exige `xml < 7.0.0`, ce qui entre en conflit direct avec `pdf ^3.14.0` (qui exige `xml ^7.0.1`). Pour ne pas casser ni rétrograder la génération de factures PDF (lot 10), nous générons directement un fichier `.xlsx` conforme au standard OOXML avec le paquet `archive` déjà installé dans le projet (zéro conflit, zéro plugin natif supplémentaire).
