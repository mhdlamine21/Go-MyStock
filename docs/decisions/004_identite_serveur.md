# 004 — Identité côté serveur et PIN local

## Contexte

Le serveur (voir 003) range chaque opération sous `utilisateurId === uid` du compte Firebase et lit
le rôle et la boutique dans `comptes/{uid}`. Or les utilisateurs locaux se connectent par PIN, et le
hash du PIN n'est jamais synchronisé (voir 002). Il faut donc relier un utilisateur local à un compte
Firebase sans envoyer son PIN.

## Options

- **A. Un compte Firebase par utilisateur**, créé par le gérant (email ou téléphone). Simple pour le
  serveur, mais lourd pour des vendeurs sans email, et il faut du réseau pour le premier accès.
- **B. Inscription de l'appareil** : le gérant lie l'appareil à la boutique (compte du gérant), les
  vendeurs gardent leur PIN local, le serveur attribue à l'appareil un plafond de rôle. Pratique sur le
  terrain, mais le serveur perd la preuve de qui a fait l'opération (il ne voit que l'appareil).
- **C. Jetons personnalisés émis par le serveur** après vérification du PIN : exige d'envoyer ou de
  synchroniser le PIN, ce qui contredit 002.

## Recommandation

Option A pour le gérant (compte Firebase, téléphone ou email), puis option B pour les vendeurs :
l'appareil est enrôlé par le gérant, l'identifiant du vendeur reste dans la charge de l'opération et le
serveur la vérifie contre la liste des membres de la boutique plutôt que contre `uid`. Il faudra alors
assouplir `verifierAppartenance` côté serveur et ajouter un test.

## Décision (module 35)

Recommandation retenue (Lamine a répondu « continue » aux propositions, ce qui vaut accord par défaut).

- Le gérant ouvre la boutique avec un compte Firebase courriel + mot de passe (`ouvrirLaBoutique`) :
  le serveur crée `boutiques/{id}` et `comptes/{uid}` avec le rôle gérant.
- Il invite un téléphone avec un code à 8 chiffres valable 15 minutes, à usage unique, stocké haché
  (`creerUnCodeDEnrolement`, `rejoindreLaBoutique`). Le téléphone se connecte en anonyme et reçoit le
  rôle prévu par le code.
- Le rôle du compte de l'appareil est un plafond : le serveur refuse toute opération au-delà. L'identité
  de la personne reste locale (code à 4 chiffres) et l'opération garde son `utilisateurId` local ; le
  serveur trace en plus `appareilUid` dans chaque opération.
- Le gérant révoque un appareil (`revoquerUnAppareil`) : ses opérations sont refusées ensuite.

Limite assumée : sur un téléphone partagé entre un gérant et un vendeur, le plafond est celui du compte
de l'appareil, et la distinction entre personnes est appliquée par l'application, pas par le serveur.
Pour une séparation stricte, enrôler un téléphone par rôle.

Fait au module 36 : écran Appareils du gérant. Fait au module 37 : premier lancement d'un téléphone
invité. Le gérant déclare à l'ouverture l'identifiant d'emplacement et le nom de la boutique ; le
serveur les rend au téléphone invité, qui recrée sa boutique locale avec les mêmes identifiants et son
propre utilisateur (rôle du code, code secret choisi sur place). Le code d'invitation n'est utilisé
qu'après validation locale du nom et du code secret.

Module 40 : les comptes (nom, rôle, statut actif) sont synchronisés, jamais le code secret. Le gérant
les envoie à la création et à la désactivation ; chaque téléphone qui ouvre ou rejoint la boutique
enregistre son propre utilisateur auprès du serveur. Un compte reçu d'un autre téléphone n'a pas de
code secret ici : le gérant doit le définir (Équipe, nouveau code) avant que la personne s'y connecte.

Limites : un code d'invitation reste consommé si le serveur échoue juste après ; règles Firestore non testées sur
émulateur ; une boutique ouverte avant ce module n'a pas d'emplacement déclaré (réinstaller l'appli de test).
