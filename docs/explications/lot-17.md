# Lot 17 : Vente à crédit fiable et atomique (`credit-fiable`)

## Bugs corrigés
1. La vente était enregistrée **avant** la dette : en cas d'échec (plafond, erreur), la vente restait considérée payée.
2. Quand le code du gérant était demandé (prix minimum, stock), l'écran faisait `return` après l'approbation : **la dette n'était jamais créée**.
3. Le montant reçu et le montant payé par ligne n'étaient pas conservés en base.
4. Un plafond à `0` était traité comme « sans limite » dans `GererLeCredit`, alors que le schéma indique « aucun crédit sans gérant ».

## Ce que ça fait
- Nouveau cas d'usage atomique **`EnregistrerVenteAvecCredit`** (réutilise `CalculateurEncaissementCredit`, `GererLeCredit`, `CalculateurDeVente`, `PolitiqueDeRemise`, `PolitiqueDePrix`, `AllocateurFefo`).
- **Toutes les vérifications** (droits, panier, remise, prix minimum, stock, client, plafond) sont exécutées **avant toute écriture**.
- **Une seule transaction SQLite** (`ExecuteurVenteCreditLocal`) écrit la vente, ses lignes, les mouvements de stock, le nouveau client éventuel, la dette et l'opération de synchro : **tout réussit ou rien**.
- L'accord du gérant couvre toutes les vérifications de la vente (prix, stock, crédit).
- **Plafond de crédit par défaut** ajouté dans **Paramètres** (`0` = code du gérant obligatoire).
- **Rapports, clôture et indicateurs du jour** ne comptent en caisse que l'argent réellement reçu (`montantRecu`).

## Changements de base (réinstallation requise)
- `ventes.montant_recu` (nullable integer)
- `lignes_de_vente.montant_paye` (nullable integer)
- `reglages_de_boutique.plafond_credit_par_defaut` (integer, défaut `0`)
