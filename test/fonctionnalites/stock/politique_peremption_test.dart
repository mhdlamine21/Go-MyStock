import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/stock/domaine/entites/lot.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/services/politique_peremption.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

final aujourdhui = DateCalendaire(2026, 10, 17);

NiveauPeremption niveauPourJours(int jours) {
  final date = aujourdhui.ajouterJours(jours);
  return PolitiquePeremption.evaluer(datePeremption: date, aujourdhui: aujourdhui).niveau;
}

LotDisponible lotDisponible(String id, DateCalendaire? date, int stock) {
  final lot = Lot(
    id: id,
    declinaisonId: "declinaison-1",
    numeroDeLot: "L-$id",
    dateDeReception: DateTime.utc(2026, 9, 1),
    datePeremption: date,
  );
  return LotDisponible(lot: lot, stock: Quantite(stock));
}

void main() {
  group("PolitiquePeremption.evaluer", () {
    test("les seuils sont 90, 60, 30, 15, 7 et 3 jours", () {
      final seuils = NiveauPeremption.values
          .map((niveau) => niveau.seuilEnJours)
          .whereType<int>()
          .toList();
      expect(seuils, [3, 7, 15, 30, 60, 90]);
    });

    test("classe chaque nombre de jours dans le bon niveau aux frontieres", () {
      expect(niveauPourJours(91), NiveauPeremption.aucun);
      expect(niveauPourJours(90), NiveauPeremption.jours90);
      expect(niveauPourJours(61), NiveauPeremption.jours90);
      expect(niveauPourJours(60), NiveauPeremption.jours60);
      expect(niveauPourJours(31), NiveauPeremption.jours60);
      expect(niveauPourJours(30), NiveauPeremption.jours30);
      expect(niveauPourJours(16), NiveauPeremption.jours30);
      expect(niveauPourJours(15), NiveauPeremption.jours15);
      expect(niveauPourJours(8), NiveauPeremption.jours15);
      expect(niveauPourJours(7), NiveauPeremption.jours7);
      expect(niveauPourJours(4), NiveauPeremption.jours7);
      expect(niveauPourJours(3), NiveauPeremption.jours3);
      expect(niveauPourJours(0), NiveauPeremption.jours3);
    });

    test("un produit est expire des le lendemain de sa date", () {
      expect(niveauPourJours(-1), NiveauPeremption.expire);
      expect(niveauPourJours(-30), NiveauPeremption.expire);
    });

    test("sans date de peremption il n'y a aucune alerte", () {
      final statut = PolitiquePeremption.evaluer(datePeremption: null, aujourdhui: aujourdhui);
      expect(statut.niveau, NiveauPeremption.aucun);
      expect(statut.joursRestants, isNull);
      expect(statut.estSurveille, isFalse);
    });

    test("expose les jours restants et l'urgence", () {
      final statut = PolitiquePeremption.evaluer(
        datePeremption: aujourdhui.ajouterJours(5),
        aujourdhui: aujourdhui,
      );
      expect(statut.joursRestants, 5);
      expect(statut.estUrgent, isTrue);
      expect(niveauPourJours(40), NiveauPeremption.jours60);
      final statutLointain = PolitiquePeremption.evaluer(
        datePeremption: aujourdhui.ajouterJours(40),
        aujourdhui: aujourdhui,
      );
      expect(statutLointain.estUrgent, isFalse);
      expect(statutLointain.estSurveille, isTrue);
    });
  });

  group("PolitiquePeremption.lotsEnAlerte", () {
    test("liste les lots en alerte du plus urgent au moins urgent", () {
      final lots = [
        lotDisponible("A", aujourdhui.ajouterJours(50), 5),
        lotDisponible("B", aujourdhui.ajouterJours(-2), 3),
        lotDisponible("C", aujourdhui.ajouterJours(6), 4),
      ];
      final alertes = PolitiquePeremption.lotsEnAlerte(lots: lots, aujourdhui: aujourdhui);
      expect(alertes.map((alerte) => alerte.lot.id).toList(), ["B", "C", "A"]);
    });

    test("ignore les lots sans stock, sans date ou hors seuil", () {
      final lots = [
        lotDisponible("A", aujourdhui.ajouterJours(5), 0),
        lotDisponible("B", null, 10),
        lotDisponible("C", aujourdhui.ajouterJours(200), 10),
      ];
      expect(PolitiquePeremption.lotsEnAlerte(lots: lots, aujourdhui: aujourdhui), isEmpty);
    });

    test("departage deux lots de meme urgence par identifiant", () {
      final lots = [
        lotDisponible("B", aujourdhui.ajouterJours(5), 1),
        lotDisponible("A", aujourdhui.ajouterJours(5), 1),
      ];
      final alertes = PolitiquePeremption.lotsEnAlerte(lots: lots, aujourdhui: aujourdhui);
      expect(alertes.map((alerte) => alerte.lot.id).toList(), ["A", "B"]);
    });
  });

  group("PolitiquePeremption.perteEstimee", () {
    test("multiplie le stock par le cout unitaire", () {
      final perte = PolitiquePeremption.perteEstimee(
        stock: const Quantite(12),
        coutUnitaire: const Montant(1500),
      );
      expect(perte, const Montant(18000));
    });

    test("la perte est nulle sans stock positif", () {
      const cout = Montant(1500);
      final perteSansStock = PolitiquePeremption.perteEstimee(
        stock: Quantite.zero,
        coutUnitaire: cout,
      );
      final perteStockNegatif = PolitiquePeremption.perteEstimee(
        stock: const Quantite(-3),
        coutUnitaire: cout,
      );
      expect(perteSansStock, Montant.zero);
      expect(perteStockNegatif, Montant.zero);
    });

    test("gere un produit au poids avec un cout au kilo et un stock en grammes", () {
      final perte = PolitiquePeremption.perteEstimee(
        stock: const Quantite(2500),
        coutUnitaire: const Montant(1800),
        diviseur: 1000,
      );
      expect(perte, const Montant(4500));
    });
  });
}
