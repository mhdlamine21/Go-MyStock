import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/fiche_de_produit.dart";

@immutable
final class EtatDesArchives {
  const EtatDesArchives({
    this.produits = const [],
    this.estEnChargement = true,
    this.messageDErreur,
    this.messageDeSucces,
  });

  final List<FicheDeProduit> produits;
  final bool estEnChargement;
  final String? messageDErreur;
  final String? messageDeSucces;

  EtatDesArchives copier({
    List<FicheDeProduit>? produits,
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
    return EtatDesArchives(
      produits: produits ?? this.produits,
      estEnChargement: estEnChargement ?? this.estEnChargement,
      messageDErreur: erreur,
      messageDeSucces: succes,
    );
  }
}
