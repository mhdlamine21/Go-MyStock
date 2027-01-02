import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";

@immutable
final class Conditionnement {
  const Conditionnement({
    required this.id,
    required this.declinaisonId,
    required this.nom,
    required this.quantiteEnBase,
  });

  final String id;
  final String declinaisonId;
  final String nom;
  final int quantiteEnBase;

  // convertit un nombre de sacs/cartons en unites de base (le stock reste en base)
  int versUnitesDeBase(int nombre) {
    return nombre * quantiteEnBase;
  }

  String libelleComplet(UniteDeBase unite) {
    if (unite == UniteDeBase.piece) {
      var mot = "pièce";
      if (quantiteEnBase > 1) {
        mot = "pièces";
      }
      return "1 $nom = $quantiteEnBase $mot";
    }
    final facteur = unite.diviseurDePrix;
    if (quantiteEnBase % facteur == 0) {
      return "1 $nom = ${quantiteEnBase ~/ facteur} ${unite.uniteDePrix.symbole}";
    }
    return "1 $nom = $quantiteEnBase ${unite.petitSymbole}";
  }
}
