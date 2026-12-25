import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/stock/domaine/entites/lot.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

// les seuils sont dans l'ordre croissant : le premier seuil atteint donne le niveau
enum NiveauPeremption {
  jours3(3),
  jours7(7),
  jours15(15),
  jours30(30),
  jours60(60),
  jours90(90),
  aucun(null),
  expire(null);

  const NiveauPeremption(this.seuilEnJours);

  final int? seuilEnJours;
}

@immutable
final class StatutPeremption {
  const StatutPeremption({required this.niveau, required this.joursRestants});

  final NiveauPeremption niveau;

  // null quand le produit n'a pas de date de peremption
  final int? joursRestants;

  bool get estExpire => niveau == NiveauPeremption.expire;

  bool get estUrgent {
    return niveau == NiveauPeremption.expire ||
        niveau == NiveauPeremption.jours3 ||
        niveau == NiveauPeremption.jours7;
  }

  bool get estSurveille => niveau != NiveauPeremption.aucun;
}

@immutable
final class LotEnAlerte {
  const LotEnAlerte({required this.lot, required this.stock, required this.statut});

  final Lot lot;
  final Quantite stock;
  final StatutPeremption statut;
}

abstract final class PolitiquePeremption {
  static StatutPeremption evaluer({
    required DateCalendaire? datePeremption,
    required DateCalendaire aujourdhui,
  }) {
    if (datePeremption == null) {
      return const StatutPeremption(niveau: NiveauPeremption.aucun, joursRestants: null);
    }
    final joursRestants = aujourdhui.joursJusqua(datePeremption);
    if (joursRestants < 0) {
      return StatutPeremption(niveau: NiveauPeremption.expire, joursRestants: joursRestants);
    }
    for (final niveau in NiveauPeremption.values) {
      final seuil = niveau.seuilEnJours;
      if (seuil == null) {
        continue;
      }
      if (joursRestants <= seuil) {
        return StatutPeremption(niveau: niveau, joursRestants: joursRestants);
      }
    }
    return StatutPeremption(niveau: NiveauPeremption.aucun, joursRestants: joursRestants);
  }

  // lots avec du stock et un niveau d'alerte, du plus urgent au moins urgent
  static List<LotEnAlerte> lotsEnAlerte({
    required Iterable<LotDisponible> lots,
    required DateCalendaire aujourdhui,
  }) {
    final enAlerte = <LotEnAlerte>[];
    for (final lotDisponible in lots) {
      if (!lotDisponible.stock.estPositive) {
        continue;
      }
      final statut = evaluer(
        datePeremption: lotDisponible.lot.datePeremption,
        aujourdhui: aujourdhui,
      );
      if (!statut.estSurveille) {
        continue;
      }
      enAlerte.add(LotEnAlerte(lot: lotDisponible.lot, stock: lotDisponible.stock, statut: statut));
    }
    enAlerte.sort(_comparerParUrgence);
    return enAlerte;
  }

  // perte potentielle en francs si tout le stock du lot est jete
  static Montant perteEstimee({
    required Quantite stock,
    required Montant coutUnitaire,
    int diviseur = 1,
  }) {
    if (!stock.estPositive) {
      return Montant.zero;
    }
    return coutUnitaire.fois(stock.unites, diviseur: diviseur);
  }

  static int _comparerParUrgence(LotEnAlerte premier, LotEnAlerte second) {
    final joursPremier = premier.statut.joursRestants ?? 0;
    final joursSecond = second.statut.joursRestants ?? 0;
    final comparaisonDesJours = joursPremier.compareTo(joursSecond);
    if (comparaisonDesJours != 0) {
      return comparaisonDesJours;
    }
    return premier.lot.id.compareTo(second.lot.id);
  }
}
