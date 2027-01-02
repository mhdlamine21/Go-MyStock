import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/reglage_de_vente.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

// vue du catalogue pour la caisse : une declinaison vendable avec son prix et son unite
@immutable
final class ArticleDeCaisse {
  const ArticleDeCaisse({
    required this.declinaisonId,
    required this.libelle,
    required this.prixDeVente,
    this.prixMinimum,
    required this.unite,
    this.codeBarres,
    this.reglage,
    this.cheminPhoto,
  });

  final String declinaisonId;

  // nom du produit, suivi de la declinaison quand le produit en a plusieurs
  final String libelle;
  final Montant prixDeVente;
  final Montant? prixMinimum;
  final UniteDeBase unite;
  final String? codeBarres;
  final ReglageDeVente? reglage;
  final String? cheminPhoto;

  // un ajout au panier vaut une piece, un kilo, un litre ou un metre
  Quantite get quantiteInitiale => Quantite(unite.diviseurDePrix);

  // les boutons plus et moins avancent d'un dixieme
  Quantite get pasDeQuantite {
    if (unite == UniteDeBase.piece) {
      return const Quantite(1);
    }
    return Quantite(unite.diviseurDePrix ~/ 10);
  }
}
