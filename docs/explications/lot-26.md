# Lot 26 : rapports, courbes, dépenses et achats

## Vérification des calculs
- **Argent encaissé** (`CalculateurDeRapports.ventes`) : seul `montantRecu` est compté en caisse (la part à crédit Lebalma reste dans les dettes).
- **Bénéfice net** (`GestionnaireDeDepenses.calculerBeneficeNet`) : `marges - pertes - dépenses`.
- **Pertes** (`CalculateurDeRapports.pertes`) : regroupées par motif insensible à la casse, valeur d'achat masquée si le rôle n'a pas `Permission.voirPrixAchat`.

## Courbes améliorées (`ecran_des_courbes.dart`)
- **Filtres de période** ajoutés : **7 jours**, **30 jours**, **Tout**.
- **Tri chronologique** des ventes avant agrégation par jour.
- **Défilement horizontal** sur la courbe des ventes pour rester lisible sur petit écran.
- Les prix d'achat restent strictement masqués au vendeur.

## Parties déclarées inachevées (volontairement)
Les modules **`achats`** et **`depenses`** disposent déjà de leur **domaine et de leurs calculs testés** (`gestionnaire_d_achats.dart`, `gestionnaire_de_depenses.dart`), mais n'ont **pas encore de tables SQLite ni d'écrans** dans cette version d'examen afin de préserver la stabilité du schéma avant le rendu.
