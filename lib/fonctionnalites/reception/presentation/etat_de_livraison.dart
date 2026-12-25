import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/ligne_de_stock_produit.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

// une ligne du bon de livraison en cours de saisie, rien n'est ecrit tant qu'on ne valide pas
@immutable
final class LigneDeLivraison {
  const LigneDeLivraison({
    required this.produit,
    required this.quantite,
    required this.coutUnitaire,
    this.datePeremption,
    this.numeroDeLot,
  });

  final LigneDeStockProduit produit;
  final Quantite quantite;
  final Montant coutUnitaire;
  final DateCalendaire? datePeremption;
  final String? numeroDeLot;

  Montant get valeur {
    return coutUnitaire.fois(quantite.unites, diviseur: produit.unite.diviseurDePrix);
  }
}

@immutable
final class EtatDeLivraison {
  const EtatDeLivraison({
    this.lignes = const [],
    this.fournisseur = "",
    this.estEnEnvoi = false,
    this.messageDErreur,
  });

  final List<LigneDeLivraison> lignes;
  final String fournisseur;
  final bool estEnEnvoi;
  final String? messageDErreur;

  bool get estVide => lignes.isEmpty;

  Montant get valeurTotale {
    var total = Montant.zero;
    for (final ligne in lignes) {
      total = total + ligne.valeur;
    }
    return total;
  }

  EtatDeLivraison copier({
    List<LigneDeLivraison>? lignes,
    String? fournisseur,
    bool? estEnEnvoi,
    String? messageDErreur,
    bool effacerErreur = false,
  }) {
    var message = messageDErreur ?? this.messageDErreur;
    if (effacerErreur) {
      message = null;
    }
    return EtatDeLivraison(
      lignes: lignes ?? this.lignes,
      fournisseur: fournisseur ?? this.fournisseur,
      estEnEnvoi: estEnEnvoi ?? this.estEnEnvoi,
      messageDErreur: message,
    );
  }
}
