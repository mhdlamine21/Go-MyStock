# Lot 6 : Facture (`facture`)

## Ce que ça fait
- Permet d'ouvrir la facture **juste après une vente** (écran de caisse) et **depuis l'historique des ventes**.
- Réutilise intégralement le domaine `facturation` (`FactureBoutique`, `LigneDeFacture`, `GenerateurDeFacture`).
- Affiche : boutique, numéro, date, client, articles avec quantité + unité, prix unitaire, total, état de chaque ligne, sous-total, remise, total, payé, et reste à payer.
- Propose **Copier pour partager** (texte prêt pour WhatsApp / SMS) et **Copier pour imprimer / PDF** (HTML imprimable).

## Fichiers principaux
- `lib/fonctionnalites/facturation/domaine/entites/facture.dart` : ajout de `unite`, `etat`, `totalConvenu`, `montantPaye`, `paye`, `resteAPayer`.
- `lib/fonctionnalites/facturation/domaine/services/generateur_de_facture.dart` : sortie texte et HTML enrichies (unité, état, payé, reste).
- `lib/fonctionnalites/facturation/presentation/ecran_de_facture.dart` : aperçu + boutons de copie/partage/HTML.
- `lib/fonctionnalites/ventes/presentation/ecran_de_caisse.dart` et `ecran_d_historique.dart` : bouton « Voir la facture » / « Facture ».
- `test/fonctionnalites/facturation/lot6_facture_test.dart`.

## Règle principale
**Aucun coût ni aucune marge n'apparaît sur la facture.** Le modèle `FactureBoutique` ne porte volontairement aucun champ de prix d'achat.

## Limite connue
L'export binaire PDF natif, la boîte de dialogue d'impression OS et le partage de fichier nécessitent d'ajouter des paquets (`pdf`, `printing`, `share_plus`), absents de `pubspec.yaml` pour ne pas alourdir `pubspec.lock`. Le texte et le HTML imprimable sont déjà prêts à être branchés dessus.
