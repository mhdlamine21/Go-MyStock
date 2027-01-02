# Lot 10 : Facture PDF (`facture-pdf-fichier`)

## Ce que ça fait
- Génère un **vrai fichier PDF** hors ligne grâce aux paquets `pdf` et `printing`.
- Embarque les polices **`Inter-Regular.otf`** et **`Inter-Bold.otf`** déjà présentes dans l'application : tous les **accents français** (`é, è, ê, à, ç, ô, û`) s'affichent proprement même sans Internet.
- Remplace les boutons « Copier pour ... » par quatre boutons clairs :
  - **Voir** (`PdfPreview`)
  - **Partager** (`Printing.sharePdf`)
  - **Enregistrer** (`FilePicker.platform.saveFile`)
  - **Imprimer** (`Printing.layoutPdf`)
- Contenu de la facture : boutique, numéro, **date et heure** (`JJ/MM/AAAA à HH h MM`), client, **personne qui a encaissé et son rôle**, toutes les lignes (unité, PU, total, état), remise éventuelle, total, **payé** et **reste à payer**.

## Règle principale
**Aucun coût d'achat ni aucune marge n'apparaît dans le PDF.** La classe `FactureBoutique` ne porte aucun prix d'achat.

## Fichiers principaux
- `lib/fonctionnalites/facturation/domaine/entites/facture.dart` : ajout de `nomCaissier` et `roleCaissier`.
- `lib/fonctionnalites/facturation/donnees/generateur_de_facture_pdf.dart` : création du document PDF.
- `lib/fonctionnalites/facturation/presentation/ecran_de_facture.dart` : écran avec **Voir**, **Partager**, **Enregistrer**, **Imprimer**.
- `lib/fonctionnalites/ventes/presentation/ecran_de_caisse.dart` et `ecran_d_historique.dart` : transmission du nom et du rôle du caissier.
- `test/fonctionnalites/facturation/lot10_facture_pdf_test.dart` : vérifie le PDF `%PDF-`, les accents, l'heure et le caissier.
