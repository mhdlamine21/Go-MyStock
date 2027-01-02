# Lot 8 : Corrections d'usage (`corrections-usage`)

## Ce que ça fait
1. **Compte en ligne dans Paramètres** : le bouton « Se déconnecter du compte en ligne » est déplacé hors du menu principal vers **Paramètres**, avec confirmation (*« La sauvegarde en ligne sera arrêtée. La boutique reste sur ce téléphone. »*). Une fois déconnecté, le bouton **« Reconnecter le compte en ligne »** permet de revenir (e-mail ou Google).
2. **Auteur dans le journal** : les tables `produits` (`cree_par`) et `historique_prix` (`modifie_par`) mémorisent l'utilisateur connecté. Le journal affiche son nom pour les nouvelles actions.
3. **Dates sans clavier** : le nouveau composant `ChampDateExpiration` propose **« Date complète »** (calendrier) ou **« Mois et année »** (deux listes déroulantes, retenu au dernier jour du mois).
4. **Alertes d'expiration par lot** : chaque lot proche ou expiré possède sa propre ligne (`AlerteDeLot` : produit, numéro de lot, reste, date d'expiration).
5. **Stock vérifié dès le panier** : sur le bouton `+` et dans la fenêtre d'article, le vendeur est limité au stock disponible (*« Il reste X »*), et le gérant confirme immédiatement. La règle métier reste aussi dans `enregistrer_vente.dart`.
6. **Après création d'un produit** : proposition *« Réceptionner une quantité maintenant ? »* (Oui ouvre directement la réception du produit, Non revient à la liste).
7. **Numéro de lot automatique** : attribué par `RecevoirMarchandise` sous la forme `L-AAAAMMJJ-01`, `L-AAAAMMJJ-02`, etc. (plus rien à taper).
8. **E-mail de vérification en français** : `setLanguageCode("fr")` avant `sendEmailVerification()` et message invitant à vérifier les courriers indésirables.

## Règle principale
Aucune règle d'argent ni de droit ne repose uniquement sur l'écran : le blocage de vente hors stock reste vérifié dans `EnregistrerVente`, et la création automatique des numéros de lot passe par le cas d'usage `RecevoirMarchandise`.

## Réglages à faire dans la console Firebase (Authentication → Templates)
- **Modèle « Validation de l'adresse e-mail »** :
  - Nom de l'expéditeur : `Go MyStock`
  - Objet : `Confirmez votre adresse e-mail`
  - Langue : vérifier que `Français` est sélectionné
  - Adresse de réponse : une adresse réelle de l'équipe (facultatif)
- **Ce que la console Firebase ne permet pas de modifier sans SMTP personnalisé** :
  - L'adresse d'expédition exacte (`noreply@<projet>.firebaseapp.com`)
  - La transformation du lien de confirmation en code à 6 chiffres (Firebase Auth envoie toujours un lien)
  - La personnalisation avancée du HTML (limitée sur le modèle par défaut)
