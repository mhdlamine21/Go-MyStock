import "package:meta/meta.dart";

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
  });

  final String declinaisonId;

  // nom du produit, suivi de la declinaison quand le produit en a plusieurs
  final String libelle;
  final Montant prixDeVente;
  final Montant? prixMinimum;
  final UniteDeBase unite;
  final String? codeBarres;

  // un ajout au panier vaut une piece, ou un kilo pour un produit au poids
  Quantite get quantiteInitiale {
    switch (unite) {
      case UniteDeBase.piece:
        return const Quantite(1);
      case UniteDeBase.gramme:
        return const Quantite(1000);
    }
  }

  // les boutons plus et moins avancent d'une piece, ou de 100 g
  Quantite get pasDeQuantite {
    switch (unite) {
      case UniteDeBase.piece:
        return const Quantite(1);
      case UniteDeBase.gramme:
        return const Quantite(100);
    }
  }
}
