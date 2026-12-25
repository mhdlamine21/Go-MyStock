import "package:go_mystock/fonctionnalites/stock/domaine/entites/mouvement_de_stock.dart";

// format d'echange avec le serveur : les memes cles que les champs du journal
// NOTE: contrat partage avec les cloud functions, le versionner avant de le changer
extension MouvementDeStockJson on MouvementDeStock {
  Map<String, Object?> versJson() {
    return {
      "id": id,
      "boutiqueId": boutiqueId,
      "emplacementId": emplacementId,
      "declinaisonId": declinaisonId,
      "lotId": lotId,
      "typeDeMouvement": type.name,
      "variation": variation.unites,
      "horodatage": horodatage.toUtc().toIso8601String(),
      "utilisateurId": utilisateurId,
      "operationId": operationId,
      "motif": motif,
    };
  }
}
