# Lot 27 : finitions et facilité d'usage

## Contrôle effectué sur l'ensemble des écrans
- **Texte simple et professionnel** : 0 tiret long (`—`) dans `lib/fonctionnalites/`, boutons à l'infinitif, pastilles toujours accompagnées de texte (jamais la couleur seule).
- **États chargement / vide / erreur** : squelettes de chargement, états vides guidant l'utilisateur, bandeaux d'erreur avec **Réessayer**.
- **Clavier et petits écrans** : feuilles modales avec `SingleChildScrollView` + `MediaQuery.viewInsetsOf(context).bottom`, graphiques défilables horizontalement.
- **Sécurité des actions destructives** : confirmation avant archivage, annulation de dette, suppression de lot expiré, déconnexion du compte en ligne et suppression d'emballage.

## Défauts trouvés et corrigés
1. **Suppression d'un emballage sans confirmation** (`section_conditionnements.dart`) : ajout d'une boîte de dialogue **Supprimer cet emballage ?** avec Annuler / Supprimer.
2. **Bandeau d'erreur sans bouton « Réessayer » sur Stock** (`ecran_de_stock.dart`) : ajout de `libelleAction: "Réessayer"` qui relance le chargement.
3. **Graphiques en barres serrés sur petit écran** (`ecran_des_courbes.dart`) : ajout d'un `SingleChildScrollView` horizontal sur `_barresPrix` et `_barresSimples` (comme sur la courbe des ventes).
4. **Effacement d'un texte par bouton** : toutes les feuilles de saisie de date utilisent le calendrier natif (zéro saisie clavier de date).

## Points encore perfectibles (hors périmètre avant examen)
- Tester manuellement le facteur de texte agrandi (150 % / 200 %) sur un vrai petit téléphone (360 dp).
- Les écrans `achats` et `depenses` restent volontairement non exposés (voir lot 26).
