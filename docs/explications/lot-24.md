# Lot 24 : sacs, cartons, gros et détail simplifiés

## Ce que ça fait
- **Question claire sur la fiche produit** : « Vendu en : **Au détail**, **En gros**, **Les deux** ».
- **Modèles rapides en un toucher** selon le type de produit (`Conditionnement.modelesPour`) :
  - poids : **sac 25 kg**, **sac 50 kg**,
  - pièce : **carton 6**, **carton 12**, **carton 24**,
  - liquide : **bidon 5 L**, **bidon 20 L**,
  - longueur : **rouleau 50 m**,
  - ou **Autre**.
- **Prix propre par emballage** : colonne nullable `conditionnements.prix_de_vente` (ex. 1 sac de 50 kg à 22 000 F même si le kilo est à 500 F). Sauvegardé et restauré dans le lot 21.
- **Vente simplifiée** (`fenetre_d_article.dart`) : boutons rapides **« 1 sac »**, **« 1 kg »** (unité de référence), boutons **+** et **-**, et pré-remplissage automatique du prix propre de l'emballage.
- **Affichage du stock en emballages** (`Conditionnement.formaterStock`) : exemple **« 12 sacs et 15 kg »**. Vendre au détail entame automatiquement un sac sans aucune manipulation car le stock reste compté en unité de base.
