import "package:go_mystock/fonctionnalites/reception/domaine/entites/reception.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/lot.dart";

// contrat partage avec les cloud functions, a versionner avant tout changement
// les couts partent dans une liste a part : le serveur les range dans une collection protegee
extension ReceptionJson on Reception {
  Map<String, Object?> versJson() {
    return {
      "id": id,
      "fournisseurNom": fournisseurNom,
      "valeurTotale": valeurTotale.francs,
      "lots": lots.map((lot) => lot.versJson()).toList(),
      "couts": coutsParLot.entries
          .map((entree) => {"lotId": entree.key, "coutUnitaire": entree.value.francs})
          .toList(),
    };
  }
}

extension LotJson on Lot {
  Map<String, Object?> versJson() {
    return {
      "id": id,
      "declinaisonId": declinaisonId,
      "numeroDeLot": numeroDeLot,
      "datePeremption": datePeremption?.formaterIso(),
      "dateDeReception": dateDeReception.toUtc().toIso8601String(),
    };
  }
}
