# Lot 16 : Boutique de démonstration et courbes (`demo-courbes`)

## Ce que ça fait
- **Boutique de démonstration séparée** (`boutique-demo`) : crée en un clic une épicerie fictive complète (produits, lots, coûts, ventes sur 7 jours, pertes) et s'**efface intégralement** sans jamais toucher les vraies données.
- **Courbes `fl_chart`** dans **Menu → Courbes et démonstration** :
  - Ventes par jour (`LineChart`)
  - Prix d'achat et de vente (`BarChart`, **masqué au vendeur**)
  - Pertes par motif (`BarChart`)
  - Ventes par vendeur (`BarChart`)

## Règle principale
**Le vendeur ne voit jamais les prix d'achat** : `LecteurDeCourbes.lire` laisse `prixAchatVente` vide si le rôle n'a pas `Permission.voirPrixAchat`.
