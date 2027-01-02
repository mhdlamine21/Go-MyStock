# Lot 21 : sauvegarde complète et restauration fiable

## Ce que ça fait
La sauvegarde et la restauration (`ChargeurSauvegardeLocale` + `ServiceSauvegardeEtRestaurationFirestore`) couvrent désormais **21 collections métier** :
- Boutique & organisation : `boutique_info`, `emplacements`, `reglages`, `utilisateurs` (sans code secret),
- Catalogue : `produits` (sans `cheminPhoto` local), `declinaisons`, `reglages_vente`, `conditionnements`, `historique_prix`,
- Stock & pertes : `lots`, `couts_lots` (exclus pour le vendeur), `mouvements` (réceptions, ventes, pertes, inventaires),
- Ventes & caisse : `ventes` (avec `montantRecu`), `lignes_de_vente` (avec `prixSouhaite` et `montantPaye`), `clotures`,
- Crédit Lebalma : `clients`, `dettes` (avec `venteId`), `paiements_dette`,
- Inventaires : `plannings_inventaire`, `sessions_inventaire`, `lignes_inventaire`.

*(Les dépenses et achats n'ont pas encore de tables SQLite dans cette version ; ils seront traités au lot 26.)*

## Jamais sauvegardé ni écrasé
- **Jamais envoyé** : `credentiels_locaux` (codes PIN/sel/empreinte), `longueurs_de_pin` (biométrie), `operations_en_attente`, `curseurs_de_synchro` et `produits.cheminPhoto`.
- **Vendeur isolé** : `couts_lots` n'est ni extrait ni restauré pour un vendeur.
- **Protection contre l'écrasement** :
  - Une donnée locale avec un `modifieLe` plus récent n'est jamais écrasée.
  - Les opérations présentes dans `operations_en_attente` (non encore envoyées) ne sont jamais écrasées.
  - Les journaux immuables (`mouvements`, `lignes_de_vente`, `historique_prix`, `paiements_dette`) sont insérés en `insertOrIgnore`.
  - La photo locale `cheminPhoto` est préservée lors d'une mise à jour distante.
- **Lots Firestore** : découpage automatique par paquets de 400 documents (limite Firestore : 500).

## Règles Firestore à republier (`firestore.rules`)
Nouvelles collections ajoutées sous `/boutiques/{boutiqueId}/` :
- `boutique_info`, `emplacements`, `plannings_inventaire` : lecture membre, écriture **gérant**.
- `reglages_vente`, `conditionnements` : lecture membre, écriture **gérant / magasinier**.
- `historique_prix` : lecture membre, création **gérant / magasinier**, modification/suppression interdites.
- `lignes_de_vente` : lecture/création membre, modification/suppression interdites.
- `clotures` : lecture/création membre, mise à jour **gérant**.
- `sessions_inventaire`, `lignes_inventaire` : lecture/création membre, mise à jour **gérant / magasinier**.
