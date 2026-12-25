import "package:go_mystock/fonctionnalites/stock/domaine/entites/lot.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/mouvement_de_stock.dart";
import "package:go_mystock/noyau/types/quantite.dart";

abstract interface class DepotDeStock {
  // ecrit les mouvements et l'operation de synchro en une seule transaction
  // rejouer le meme identifiant d'operation ne change rien
  Future<void> enregistrerOperation({
    required String operationId,
    required List<MouvementDeStock> mouvements,
  });

  // tous les lots de la declinaison avec leur stock calcule depuis le journal
  Future<List<LotDisponible>> lotsDisponibles(String declinaisonId);

  Future<Quantite> stockTotal(String declinaisonId);
}
