import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/stock/domaine/entites/mouvement_de_stock.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/services/calculateur_de_stock.dart";
import "package:go_mystock/noyau/constantes.dart";
import "package:go_mystock/noyau/types/quantite.dart";

MouvementDeStock mouvement(String id, int variation, {String? lotId, String? motif}) {
  var type = TypeDeMouvement.reception;
  if (variation < 0) {
    type = TypeDeMouvement.perte;
  }
  final resultat = MouvementDeStock.creer(
    id: id,
    boutiqueId: "boutique-1",
    emplacementId: "emplacement-1",
    declinaisonId: "declinaison-1",
    lotId: lotId,
    type: type,
    variation: Quantite(variation),
    horodatage: DateTime.utc(2026, 10, 17),
    utilisateurId: "utilisateur-1",
    operationId: "operation-$id",
    motif: motif ?? "test",
  );
  return resultat.valeurOuNull!;
}

void main() {
  group("CalculateurDeStock", () {
    test("le stock d'un journal vide est zero", () {
      expect(CalculateurDeStock.stockTotal(const []), Quantite.zero);
    });

    test("le stock total est la somme des variations", () {
      final journal = [mouvement("1", 120), mouvement("2", -20), mouvement("3", -5)];
      expect(CalculateurDeStock.stockTotal(journal), const Quantite(95));
    });

    test("ignore un mouvement rejoue avec le meme identifiant", () {
      final journal = [mouvement("1", 10), mouvement("1", 10), mouvement("2", -3)];
      expect(CalculateurDeStock.stockTotal(journal), const Quantite(7));
    });

    test("regroupe le stock par lot et par absence de lot", () {
      final journal = [
        mouvement("1", 10, lotId: "A"),
        mouvement("2", 6, lotId: "B"),
        mouvement("3", -4, lotId: "A"),
        mouvement("4", -1),
      ];
      final stocks = CalculateurDeStock.stockParLot(journal);
      expect(stocks["A"], const Quantite(6));
      expect(stocks["B"], const Quantite(6));
      expect(stocks[IDENTIFIANT_SANS_LOT], const Quantite(-1));
    });

    test("signale les lots a stock negatif comme anomalies, tries par identifiant", () {
      final journal = [
        mouvement("1", 2, lotId: "B"),
        mouvement("2", -5, lotId: "B"),
        mouvement("3", 1, lotId: "A"),
        mouvement("4", -4, lotId: "C"),
      ];
      final stocks = CalculateurDeStock.stockParLot(journal);
      expect(CalculateurDeStock.lotsEnAnomalie(stocks), ["B", "C"]);
    });

    test("un stock a zero n'est pas une anomalie", () {
      final journal = [mouvement("1", 3, lotId: "A"), mouvement("2", -3, lotId: "A")];
      final stocks = CalculateurDeStock.stockParLot(journal);
      expect(CalculateurDeStock.lotsEnAnomalie(stocks), isEmpty);
    });
  });
}
