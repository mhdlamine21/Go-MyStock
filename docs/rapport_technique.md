# Go MyStock : Rapport technique

## 1. Contexte et objectif
**Go MyStock** est une application mobile Flutter conçue pour les commerces de proximité au Sénégal. Elle permet de vendre rapidement même sans connexion Internet, de gérer des prix négociés et la vente à crédit (**Lebalma**), de suivre les lots et dates d'expiration, et de sécuriser les coûts d'achat selon le rôle (**gérant**, **magasinier**, **vendeur**).

## 2. Architecture logicielle
```mermaid
flowchart LR
  UI["presentation/\n(Écrans Flutter, Riverpod)"] --> DOM["domaine/\n(Règles métier pures)"]
  UI --> DAT["donnees/\n(Drift SQLite, Firestore, PDF, XLSX)"]
  DAT --> DOM
  DAT --> DB["SQLite local\n(source de vérité)"]
  DAT --> FB["Firebase\n(Auth + Firestore)"]
```

La séparation stricte des couches est contrôlée automatiquement en CI par `outils/verifier_couches.sh` :
- `domaine/` ne dépend jamais de Flutter, Drift ou Firebase.
- `donnees/` ne dépend jamais de `presentation/`.

## 3. Schéma SQLite local (Drift, 25 tables)
### Boutique, sécurité et réglages
| Table | Colonnes clés | Synchronisée |
|---|---|---|
| `boutiques` | `id`, `nom`, `creeLe` | Oui (`boutique_info`) |
| `emplacements` | `id`, `boutiqueId`, `nom` | Oui |
| `reglages_de_boutique` | `boutiqueId`, `delaiDInactiviteEnMinutes`, `remplirPrixAutomatiquement`, `plafondCreditParDefaut`, `notificationsActivees`, `derniereNotificationJour`, `modifieLe` | Oui (`reglages`) |
| `utilisateurs` | `id`, `boutiqueId`, `nom`, `role`, `estActif`, `creeLe`, `modifieLe` | Oui (sans secret) |
| `credentiels_locaux` | `utilisateurId`, `sel`, `empreinte`, `iterations`, `echecsConsecutifs`, `verrouilleJusqua` | **Non** |
| `longueurs_de_pin` | `utilisateurId`, `sel`, `longueur`, `biometrieActivee` | **Non** |

### Catalogue et stock
| Table | Colonnes clés | Synchronisée |
|---|---|---|
| `produits` | `id`, `boutiqueId`, `nom`, `categorie`, `uniteDeBase`, `estArchive`, `creePar`, `cheminPhoto`, `creeLe`, `modifieLe` | Oui (sans `cheminPhoto`) |
| `declinaisons` | `id`, `produitId`, `libelle`, `codeBarres`, `prixDeVente`, `prixMinimum`, `seuilDAlerte`, `estParDefaut`, `estArchive`, `creeLe`, `modifieLe` | Oui |
| `reglages_de_vente` | `declinaisonId`, `unites`, `unitePrix`, `aDateExpiration` | Oui |
| `conditionnements` | `id`, `declinaisonId`, `nom`, `quantiteEnBase`, `prixDeVente` | Oui |
| `historique_prix` | `id`, `declinaisonId`, `ancienPrix`, `nouveauPrix`, `modifiePar`, `modifieLe` | Oui (immuable) |
| `lots` | `id`, `declinaisonId`, `numeroDeLot`, `datePeremption`, `dateDeReception` | Oui |
| `couts_lots` | `lotId`, `coutUnitaire` | Oui (**interdit au vendeur**) |
| `mouvements_de_stock` | `id`, `boutiqueId`, `emplacementId`, `declinaisonId`, `lotId`, `typeDeMouvement`, `variation`, `horodatage`, `utilisateurId`, `operationId`, `motif` | Oui (immuable) |

### Ventes, caisse et crédit Lebalma
| Table | Colonnes clés | Synchronisée |
|---|---|---|
| `ventes` | `id`, `boutiqueId`, `emplacementId`, `utilisateurId`, `creeLe`, `sousTotal`, `remiseMontant`, `remisePourcentage`, `total`, `montantRecu`, `modeDePaiement`, `clientNom`, `statut`, `derogationMotif`, `remiseApprouveePar` | Oui |
| `lignes_de_vente` | `id`, `venteId`, `declinaisonId`, `libelle`, `quantite`, `prixUnitaire`, `prixSouhaite`, `diviseurDePrix`, `totalLigne`, `montantPaye` | Oui (immuable) |
| `clotures` | `id`, `boutiqueId`, `emplacementId`, `utilisateurId`, `jour`, `nombreDeVentes`, `totalDesVentes`, `fondDeCaisse`, `especesAttendues`, `especesComptees`, `creeLe`, `note` | Oui |
| `clients` | `id`, `boutiqueId`, `nom`, `telephone`, `plafondCredit`, `creeLe` | Oui |
| `dettes` | `id`, `boutiqueId`, `clientId`, `venteId`, `montantInitial`, `echeance`, `statut`, `motifAnnulation`, `annuleePar`, `creeLe` | Oui |
| `paiements_dette` | `id`, `detteId`, `montant`, `modeDePaiement`, `utilisateurId`, `creeLe` | Oui (immuable) |

### Inventaires et file de synchronisation
| Table | Colonnes clés | Synchronisée |
|---|---|---|
| `plannings_d_inventaire` | `id`, `boutiqueId`, `titre`, `frequence`, `assigneA`, `prochaineEcheance`, `actif`, `creePar`, `creeLe` | Oui |
| `sessions_d_inventaire` | `id`, `boutiqueId`, `planningId`, `utilisateurId`, `creeLe`, `valideLe`, `validePar`, `statut` | Oui |
| `lignes_d_inventaire` | `id`, `sessionId`, `declinaisonId`, `lotId`, `attendu`, `trouve`, `conforme` | Oui |
| `operations_en_attente` | `id`, `typeDOperation`, `chargeJson`, `statut`, `creeLe` | **Non** |
| `curseurs_de_synchro` | `ressource`, `curseur` | **Non** |

## 4. Règles métier et sécurité critiques
- **Transaction atomique de vente à crédit** (`EnregistrerVenteAvecCredit`) : toutes les règles (panier, remise, prix minimum, stock FEFO, client, plafond) sont validées **avant toute écriture** ; la vente, les lignes, les mouvements, le nouveau client éventuel, la dette et l'opération de synchro sont écrits dans **une seule transaction SQLite**.
- **Plafond crédit à `0`** : exige obligatoirement le code d'un gérant.
- **Matrice de rôles** (`PolitiqueDePermissions` + `firestore.rules`) :
  - `vendeur` : vente, cahier client, ses inventaires ; **aucun accès aux coûts d'achat ni aux marges**.
  - `magasinier` : catalogue, réceptions, lots, coûts, inventaires.
  - `gerant` : droits complets, paramètres, équipe, clôtures, export Excel, échéances crédit.
- **Verrouillage instantané** : dès que l'application passe en arrière-plan (`AppLifecycleState.paused`), sauf fenêtres système autorisées (`GardeVerrouillage`). L'empreinte ou le visage est proposé automatiquement une fois ; le panier et l'écran sont conservés pour le même utilisateur et effacés pour tout autre compte.
- **Protection des exports** :
  - Factures PDF hors ligne avec police Inter embarquée (accents français garantis).
  - Export Excel `.xlsx` multi-feuilles filtré avec neutralisation des formules (`=`, `+`, `-`, `@`).

## 5. Hors ligne et sauvegarde complète
La base SQLite locale est la source de vérité unique. `ChargeurSauvegardeLocale` + `ServiceSauvegardeEtRestaurationFirestore` synchronisent les **21 collections métier** par paquets de 400 documents (limite Firestore : 500) :
- Les journaux immuables (`mouvements`, `lignes_de_vente`, `historique_prix`, `paiements_dette`) sont insérés en `insertOrIgnore`.
- Les enregistrements locaux plus récents (`modifieLe`) ou référencés par `operations_en_attente` ne sont jamais écrasés.

## 6. Tests automatisés
Plus de **751 tests unitaires et widgets** couvrent le domaine pur, les dépôts Drift en mémoire, la transaction atomique crédit, la sauvegarde aller-retour, la sécurité des rôles, la protection Excel, les PDF, la biométrie et les notifications.

## 7. Limites connues et évolutions futures
- **Modules `achats` et `depenses`** : domaine et calculs prêts, écrans et persistance reportés après l'examen.
- **Photos produits** : stockées localement uniquement (pas de Firebase Storage dans cette version).
- **Migrations de schéma Drift** : à activer dès `schemaVersion = 2` après la première mise en production.
