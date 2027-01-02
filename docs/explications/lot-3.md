# Lot 3 : Réception facile et alerte (`reception-simple`)

## Ce que ça fait
- **Réception** (simple et bon de livraison) :
  - choix direct de l'unité (`g`, `kg`, `t` ; `ml`, `cl`, `L` ; `cm`, `m`) avec conversion automatique vers l'unité de base,
  - champ coût en **« Total payé (FCFA) »** par défaut, avec bouton **« Saisir le prix par unité »**,
  - aperçu en direct pour les rôles autorisés à voir les marges (gérant / magasinier) : `soit 600 F le kilo · vendu 800 F · gain 200 F`.
- **Seuil d'alerte** (fiche produit) : nombre + choix d'unité dans la famille du produit (ex. seuil saisi en tonne).

## Fichiers principaux
- `lib/fonctionnalites/reception/domaine/services/resume_de_cout.dart` : délègue le calcul à `CalculateurDeCout.coutParUniteDeVente` et formate le résumé.
- `lib/fonctionnalites/catalogue/presentation/feuille_de_reception.dart` : sélecteur d'unité, total payé par défaut, résumé de coût protégé par `Permission.voirMarges`.
- `lib/fonctionnalites/reception/presentation/feuille_de_ligne_de_livraison.dart` : même expérience pour les livraisons multi-produits.
- `lib/fonctionnalites/catalogue/presentation/formulaire_de_produit.dart` : sélecteur d'unité pour le seuil d'alerte.
- `test/fonctionnalites/reception/lot3_reception_simple_test.dart` : tests `20 t / 12 000 000 F → 600 F/kg`, deux lots à coûts distincts, seuil en tonne.

## Règle principale
**Le vendeur ne voit jamais un coût ni un gain.** L'aperçu `soit … F · vendu … F · gain … F` n'est affiché que si `PolitiqueDePermissions.autorise(session.role, Permission.voirMarges)` est vrai.
