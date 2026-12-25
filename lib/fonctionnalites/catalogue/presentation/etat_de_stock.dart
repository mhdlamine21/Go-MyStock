import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/ligne_de_stock_produit.dart";

@immutable
final class EtatDeStock {
  const EtatDeStock({
    this.lignes = const [],
    this.texteRecherche = "",
    this.estEnChargement = true,
    this.messageDErreur,
    this.messageDeSucces,
  });

  final List<LigneDeStockProduit> lignes;
  final String texteRecherche;
  final bool estEnChargement;
  final String? messageDErreur;
  final String? messageDeSucces;

  EtatDeStock copier({
    List<LigneDeStockProduit>? lignes,
    String? texteRecherche,
    bool? estEnChargement,
    String? messageDErreur,
    String? messageDeSucces,
    bool effacerMessages = false,
  }) {
    var erreur = messageDErreur ?? this.messageDErreur;
    var succes = messageDeSucces ?? this.messageDeSucces;
    if (effacerMessages) {
      erreur = messageDErreur;
      succes = messageDeSucces;
    }
    return EtatDeStock(
      lignes: lignes ?? this.lignes,
      texteRecherche: texteRecherche ?? this.texteRecherche,
      estEnChargement: estEnChargement ?? this.estEnChargement,
      messageDErreur: erreur,
      messageDeSucces: succes,
    );
  }
}
