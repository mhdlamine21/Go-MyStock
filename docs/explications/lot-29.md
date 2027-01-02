# Lot 29 : sécurité finale (`securite-finale`)

## Ce que ça fait
Ce lot corrige les points de sécurité relevés après audit :
1. **Règles Firestore renforcées** : validation stricte des champs, des types et des bornes sur les collections sensibles (`ventes`, `lignes_de_vente`, `mouvements`, `clients`, `dettes`, `paiements_dette`, `clotures`, `sessions_inventaire`, `lignes_inventaire`). Un vendeur ne peut créer que des mouvements de type `vente` avec une quantité négative et son propre `utilisateurId`.
2. **Sauvegarde vendeur alignée sur les règles** : un compte vendeur n'envoie plus de collections qui lui sont interdites (`clotures`, `sessions_inventaire`, `lignes_inventaire`, `lignes_de_vente`, `produits`, `couts_lots`, ni de mouvements autres que ses propres ventes négatives).
3. **Droits par rôle sur les rapports, courbes et inventaires** :
   - Précision sur l'audit : `consulter_rapports.dart` vérifiait déjà les permissions `vendre`, `declarerPerte` et `voirPrixAchat` (coûts masqués au vendeur). Le vrai manque était l'absence de filtre par `utilisateurId` : un vendeur voyait les ventes de ses collègues.
   - `LecteurDeCourbes` filtre maintenant les ventes par vendeur et n'affiche plus `pertesParMotif` au vendeur.
   - `DepotDInventairesLocal` ne montre au vendeur que les inventaires qui lui sont confiés (`assigneA == utilisateurId`) et ses propres sessions. Le bouton « Vérifier maintenant » libre est réservé à ceux qui ont `Permission.lancerInventaire`.
   - `EcranMenu` masque `Rapports` et `Courbes` aux rôles sans droit de vente ni de déclaration de perte.
4. **Compte désactivé bloqué** :
   - `ControleurDeConnexion.ouvrirParBiometrie` relit l'utilisateur dans la base locale avant d'ouvrir la session.
   - `_ouvrirSession` refuse tout compte avec `estActif == false`.
   - `ControleurDeLaSynchroAuto` ferme immédiatement la session active si la synchronisation vient de désactiver l'utilisateur.
5. **Signature release obligatoire** :
   - `android/app/build.gradle.kts` refuse désormais de construire un APK ou bundle release si `android/key.properties` manque, sauf si la propriété explicite `-PautoriserSignatureDebug=true` est passée (utile uniquement en CI).

## Fichiers modifiés ou ajoutés
- `firestore.rules`
- `lib/fonctionnalites/synchronisation/donnees/sauvegarde_et_restauration_firestore.dart`
- `lib/fonctionnalites/synchronisation/presentation/controleur_de_la_synchro_auto.dart`
- `lib/fonctionnalites/rapports/domaine/cas_d_usage/consulter_rapports.dart`
- `lib/fonctionnalites/rapports/presentation/controleur_de_rapports.dart`
- `lib/fonctionnalites/rapports/donnees/service_demo_et_courbes.dart`
- `lib/fonctionnalites/rapports/presentation/ecran_des_courbes.dart`
- `lib/fonctionnalites/inventaire/donnees/depot_d_inventaires_local.dart`
- `lib/fonctionnalites/inventaire/presentation/ecran_gestion_inventaires.dart`
- `lib/fonctionnalites/authentification/presentation/controleur_de_connexion.dart`
- `lib/fonctionnalites/menu/presentation/ecran_menu.dart`
- `android/app/build.gradle.kts`
- `test/fonctionnalites/authentification/lot29_securite_finale_test.dart`

## Règle principale
La sécurité ne repose jamais sur l'interface seule : les droits et les bornes sont contrôlés dans le serveur (`firestore.rules`), dans le `domaine` (`ConsulterRapports`), dans la couche `donnees` (`ServiceSauvegardeEtRestaurationFirestore`, `LecteurDeCourbes`, `DepotDInventairesLocal`), et à l'ouverture de session (`ControleurDeConnexion`, `ControleurDeLaSynchroAuto`).

## Essais à faire dans la console Firebase (Simulateur de règles)
Après publication de `firestore.rules` dans Cloud Firestore > Règles :
1. **Vendeur, mouvement de réception** (`create` sur `/boutiques/b1/mouvements/m1`, `typeDeMouvement: "reception"`, `variation: 5`) : **refusé**.
2. **Vendeur, mouvement de vente positif** (`typeDeMouvement: "vente"`, `variation: 2`, `utilisateurId: uidVendeur`) : **refusé**.
3. **Vendeur, mouvement de vente au nom d'un autre** (`typeDeMouvement: "vente"`, `variation: -2`, `utilisateurId: "autre-uid"`) : **refusé**.
4. **Vendeur, mouvement de vente valide** (`boutiqueId: "b1"`, `typeDeMouvement: "vente"`, `variation: -2`, `utilisateurId: uidVendeur`, champs attendus uniquement) : **autorisé**.
5. **Champ inconnu** (`create` sur `/boutiques/b1/clients/c1` avec un champ `hack: true`) : **refusé**.
6. **Montant négatif ou trop grand** (`create` sur `/boutiques/b1/dettes/d1` avec `montantInitial: -500` ou `2000000000`) : **refusé**.
7. **Boutique incohérente** (`create` sur `/boutiques/b1/ventes/v1` avec `boutiqueId: "b2"`) : **refusé**.
8. **Lecture des coûts par vendeur** (`get` sur `/boutiques/b1/couts_lots/l1`) : **refusé**.
9. **Gérant, vente et mouvement valides** : **autorisé**.

## Proposition à valider (non modifiée)
Le workflow `.github/workflows/deploy_vercel.yml` publie automatiquement une version web sur Vercel à chaque `push` sur `develop`.
Si vous ne souhaitez plus publier automatiquement le web à chaque fusion, je propose de remplacer le déclencheur `on: push: branches: [develop]` par `workflow_dispatch:` uniquement (déploiement manuel à la demande), sans supprimer le fichier. **Aucune modification n'a été faite sur ce fichier en attendant votre accord.**
