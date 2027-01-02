# Lot 20 : photos des produits

## Ce que ça fait
Chaque produit peut maintenant avoir une photo **facultative**, prise avec la caméra ou choisie dans la galerie du téléphone. L'image est redimensionnée (`800 × 800` max, qualité 80 %) puis copiée dans le dossier privé de l'application (`photos_produits`), et seul son chemin local est enregistré en base (`produits.chemin_photo`).

La vignette apparaît :
- sur la **grille de vente** (lot 18),
- dans la **liste du stock** (clic pour zoomer en plein écran),
- sur la **fiche produit** avec les boutons **Prendre une photo**, **Galerie** et **Retirer** (clic pour zoomer en plein écran).

Sans photo (ou si le fichier local n'existe plus), une icône propre s'affiche à la place : aucun écran ne casse jamais.

## Décision : pas de sauvegarde en ligne des photos pour l'instant
Les photos ne sont **pas** envoyées vers Firebase Storage / Firestore dans cette version :
- l'application reste légère, rapide et compatible avec l'usage hors ligne et les forfaits mobiles modestes,
- aucune facturation de stockage cloud supplémentaire n'est requise avant l'examen,
- la sauvegarde en ligne continue de protéger toutes les données métier (produits, prix, stocks, ventes, clients, dettes et paiements).

En cas de changement de téléphone, les produits réapparaissent immédiatement avec une icône par défaut et l'utilisateur peut reprendre les photos s'il le souhaite.

## Fichiers principaux
- `pubspec.yaml` : ajout de `image_picker` et déclaration directe de `path_provider`.
- `lib/noyau/donnees/tables/tables_catalogue.dart` : colonne facultative `cheminPhoto` sur `Produits`.
- `lib/fonctionnalites/catalogue/presentation/vignette_produit.dart` : copie locale privée et widget `VignetteProduit` (icône par défaut + zoom `InteractiveViewer`).
- `lib/fonctionnalites/catalogue/domaine/...` et `lib/fonctionnalites/catalogue/donnees/...` : passage de `cheminPhoto` dans la création, modification, liste stock, recherche et grille de caisse.
- `lib/fonctionnalites/catalogue/presentation/formulaire_de_produit.dart`, `ecran_de_stock.dart` et `lib/fonctionnalites/ventes/presentation/composants_de_caisse.dart` : affichage de la vignette et choix caméra / galerie / retrait.
- `test/fonctionnalites/catalogue/lot20_photos_produits_test.dart` : tests d'enregistrement, lecture, retrait et icône par défaut.

## Règle principale
La photo est strictement facultative et stockée localement sur le téléphone (redimensionnée à 800 px max) : son absence ou sa suppression ne bloque jamais la création, la modification ou la vente d'un produit.
