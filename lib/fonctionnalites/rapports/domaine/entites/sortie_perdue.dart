import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

// une ligne de perte, casse ou don lue dans le journal de stock
@immutable
final class SortiePerdue {
  const SortiePerdue({
    required this.operationId,
    required this.type,
    required this.motif,
    required this.quantite,
    required this.diviseurDePrix,
    this.coutUnitaire,
  });

  final String operationId;
  final TypeDeMouvement type;
  final String motif;

  // toujours positive : la sortie est deja comptee comme perte
  final Quantite quantite;
  final int diviseurDePrix;

  // null si le lot n'a pas de prix d'achat connu
  final Montant? coutUnitaire;
}
