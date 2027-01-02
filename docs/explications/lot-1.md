# Lot 1 : Inscription et connexion simples (`inscription-simple`)

## Ce que ça fait
Ce lot corrige le plantage de « Continuer avec Google » sur un compte existant et découpe la création d'un compte gérant en trois étapes claires :

1. **Étape A** : bouton **Continuer avec Google** en premier, ou formulaire e-mail avec **mot de passe + confirmation** et bouton afficher / masquer.
2. **Étape B** *(e-mail uniquement)* : Firebase envoie un **lien** (pas un code). L'écran propose **J'ai cliqué**, **Renvoyer** et **Annuler**.
3. **Étape C** *(après vérification du lien ou après Google pour un nouveau compte)* : nom de la boutique, votre nom, et **code secret saisi deux fois** (avec afficher / masquer).

Si un utilisateur quitte au milieu de l'inscription puis revient avec la même adresse et le même mot de passe, l'application reprend automatiquement à l'étape B (e-mail non vérifié) ou à l'étape C (e-mail déjà vérifié), sans bloquer sur « adresse déjà utilisée ».

## Fichiers principaux
- `lib/fonctionnalites/authentification/domaine/depots/service_d_authentification_cloud.dart` : ajout de `ResultatPreparationEmail` et des méthodes `preparerInscriptionEmail`, `verifierEmailActuel`, `renvoyerEmailDeVerification`.
- `lib/fonctionnalites/authentification/donnees/service_d_authentification_firebase.dart` : implémentation Firebase Auth (`sendEmailVerification`, `reload`, `emailVerified`) et reprise d'un compte incomplet.
- `lib/fonctionnalites/authentification/donnees/service_d_authentification_desactive.dart` : adaptation de l'implémentation hors ligne.
- `lib/fonctionnalites/authentification/presentation/etat_de_connexion.dart` : phases `verificationEmail` et `detailsBoutique`, champs `messageDInfo`, `emailEnAttente`, `nomPropose`.
- `lib/fonctionnalites/authentification/presentation/controleur_de_connexion.dart` : correction de `connecterParGoogle` (plus de `Pin.creer("").valeurOuNull!`), ajout de `commencerInscriptionEmail`, `verifierLienEmail`, `renvoyerLienEmail`, `annulerInscription`, `finaliserInscription`.
- `lib/fonctionnalites/authentification/presentation/vues_de_compte.dart` et `ecran_de_connexion.dart` : écrans des étapes A, B et C.
- `test/fonctionnalites/authentification/lot1_inscription_test.dart` : tests automatisés des cas du lot 1.

## Règle principale
**Jamais de `!` sur une saisie utilisateur, et aucune boutique créée avant la vérification d'identité.**
- Google existant → connexion directe (ou choix d'un nouveau code secret si l'appareil ne connaît pas encore l'utilisateur).
- Google nouveau → étape C.
- E-mail → lien vérifié obligatoire avant l'étape C.
- Toute erreur renvoie un message clair en français.
