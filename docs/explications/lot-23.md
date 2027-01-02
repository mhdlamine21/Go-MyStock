# Lot 23 : verrouillage instantané et biométrie automatique

## Ce que ça fait
- **Verrouillage immédiat dès que l'application quitte l'écran** (`AppLifecycleState.paused` dans `SurveillantDInactivite`).
- **Exceptions obligatoires** gérées par `GardeVerrouillage` (avec compteur imbriqué et grâce de 1,5 s au retour) pour éviter toute boucle de verrouillage :
  - appareil photo et galerie (`ImagePicker`),
  - scanner code-barres / QR (`BoutonDeScan`),
  - partage PDF (`Printing.sharePdf`),
  - impression PDF (`Printing.layoutPdf` dans la facture, la fiche produit et les lots),
  - sélection / enregistrement de fichiers (`FilePicker`),
  - connexion Google (`_googleSignIn.signIn()`),
  - fenêtre d'empreinte / visage elle-même (`local_auth`).
- **Empreinte / visage automatique** (déjà branché dans `ecran_de_connexion.dart`) : proposé automatiquement **une fois** à chaque verrouillage ou retour si l'option est activée ; « Annuler » affiche proprement le clavier du code PIN (sans erreur rouge), et le bouton reste disponible pour relancer.
- **Retour sur le même écran et panier conservé** :
  - `VerrouilleurDeSession.verrouillerEnArrierePlan(ref)` ferme la session sans effacer `fournisseurControleurDeCaisse` ni changer d'onglet.
  - Si le **même utilisateur** se reconnecte, il retrouve exactement son écran et son panier.
  - Si un **autre utilisateur** se connecte, `preparerPourNouvelleSession` efface toutes les données en mémoire et revient à l'accueil.

## Règle principale
Aucune fenêtre système autorisée ne déclenche le verrouillage, et un autre compte ne voit jamais les données ni le panier de l'utilisateur précédent.
