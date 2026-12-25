import "package:go_mystock/fonctionnalites/stock/domaine/entites/mouvement_de_stock.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente_consultee.dart";

abstract interface class DepotDeVentes {
  // ecrit la vente, ses lignes, ses mouvements de stock et l'operation de synchro ensemble
  // rejouer la meme vente ne change rien
  Future<void> enregistrerVente({
    required Vente vente,
    required List<MouvementDeStock> mouvements,
  });

  // ventes d'une boutique depuis un instant, les plus recentes d'abord
  Future<List<VenteConsultee>> ventesDepuis({required String boutiqueId, required DateTime debut});

  Future<VenteConsultee?> trouverVente(String venteId);

  // les sorties de stock ecrites par la vente, lot par lot
  Future<List<MouvementDeStock>> mouvementsDeLaVente(String venteId);

  // passe la vente a annulee, ecrit les mouvements inverses et l'operation de synchro ensemble
  // rejouer la meme annulation ne change rien
  Future<void> enregistrerAnnulation({
    required String venteId,
    required String operationId,
    required List<MouvementDeStock> mouvements,
  });
}
