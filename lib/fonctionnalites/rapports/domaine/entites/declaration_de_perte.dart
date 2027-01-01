import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

// une declaration de perte, casse ou don : les lots touches sont regroupes par operation
@immutable
final class DeclarationDePerte {
  const DeclarationDePerte({
    required this.operationId,
    required this.type,
    required this.motif,
    required this.produitLibelle,
    required this.quantite,
    required this.diviseurDePrix,
    required this.declarantNom,
    required this.declareLe,
    this.unite,
    this.valeurDAchat,
    this.estValeurIncomplete = false,
  });

  final String operationId;
  final TypeDeMouvement type;
  final String motif;
  final String produitLibelle;

  // toujours positive : la sortie est deja une perte
  final Quantite quantite;
  final int diviseurDePrix;
  final String declarantNom;
  final DateTime declareLe;
  final UniteDeBase? unite;

  // null quand le role ne voit pas les prix d'achat ou qu'aucun lot n'a de cout
  final Montant? valeurDAchat;

  // vrai si certains lots de la declaration n'ont pas de prix d'achat connu
  final bool estValeurIncomplete;

  DeclarationDePerte sansValeur() {
    return DeclarationDePerte(
      operationId: operationId,
      type: type,
      motif: motif,
      produitLibelle: produitLibelle,
      quantite: quantite,
      diviseurDePrix: diviseurDePrix,
      declarantNom: declarantNom,
      declareLe: declareLe,
      unite: unite,
    );
  }
}
