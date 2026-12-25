import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/stock/domaine/entites/lot.dart";
import "package:go_mystock/fonctionnalites/tableau_de_bord/domaine/entites/situation_de_boutique.dart";
import "package:go_mystock/fonctionnalites/tableau_de_bord/domaine/entites/tableau_de_bord.dart";
import "package:go_mystock/fonctionnalites/tableau_de_bord/domaine/services/generateur_de_tableau_de_bord.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

final DateCalendaire AUJOURDHUI = DateCalendaire(2026, 10, 18);

SituationDeLot lot(String id, {int? jours, int stock = 10, int? cout = 100, String d = "A"}) {
  DateCalendaire? peremption;
  if (jours != null) {
    peremption = AUJOURDHUI.ajouterJours(jours);
  }
  Montant? coutUnitaire;
  if (cout != null) {
    coutUnitaire = Montant(cout);
  }
  return SituationDeLot(
    lot: Lot(
      id: id,
      declinaisonId: d,
      numeroDeLot: id,
      dateDeReception: DateTime.utc(2026, 9, 1),
      datePeremption: peremption,
    ),
    stock: Quantite(stock),
    coutUnitaire: coutUnitaire,
  );
}

SituationDeDeclinaison declinaison(
  String id,
  List<SituationDeLot> lots, {
  int? total,
  int? seuil,
  int diviseur = 1,
  String? codeBarres,
}) {
  var somme = 0;
  for (final l in lots) {
    somme += l.stock.unites;
  }
  Quantite? seuilDAlerte;
  if (seuil != null) {
    seuilDAlerte = Quantite(seuil);
  }
  return SituationDeDeclinaison(
    declinaisonId: id,
    libelle: "produit $id",
    stockTotal: Quantite(total ?? somme),
    lots: lots,
    diviseurDePrix: diviseur,
    seuilDAlerte: seuilDAlerte,
    codeBarres: codeBarres,
  );
}

TableauDeBord generer(List<SituationDeDeclinaison> declinaisons, {bool couts = true}) {
  return GenerateurDeTableauDeBord.generer(
    situation: SituationDeBoutique(
      declinaisons: declinaisons,
      ventesDuJour: const Montant(42000),
      nombreDeVentesDuJour: 7,
    ),
    aujourdhui: AUJOURDHUI,
    peutVoirLesCouts: couts,
  );
}

TacheDuJour? tache(TableauDeBord tableau, TypeDeTache type) {
  for (final t in tableau.taches) {
    if (t.type == type) {
      return t;
    }
  }
  return null;
}

void main() {
  group("GenerateurDeTableauDeBord", () {
    test("une boutique sans alerte a un tableau vide mais des indicateurs", () {
      final tableau = generer([declinaison("A", [lot("l1", jours: 200)])]);
      expect(tableau.estVide, isTrue);
      expect(tableau.indicateurs.ventesDuJour, const Montant(42000));
      expect(tableau.indicateurs.nombreDeVentes, 7);
      expect(tableau.indicateurs.nombreDeProduitsEnStock, 1);
      expect(tableau.indicateurs.nombreDAlertes, 0);
      expect(tableau.perteExposee, Montant.zero);
    });

    test("un lot expire donne une tache avec la perte chiffree", () {
      final tableau = generer([declinaison("A", [lot("l1", jours: -1, stock: 6, cout: 250)])]);
      final lotsExpires = tache(tableau, TypeDeTache.lotsExpires)!;
      expect(lotsExpires.declinaisonIds, ["A"]);
      expect(lotsExpires.perteEstimee, const Montant(1500));
      expect(tableau.perteExposee, const Montant(1500));
    });

    test("le jour de la date limite le lot n'est pas encore expire", () {
      final tableau = generer([declinaison("A", [lot("l1", jours: 0)])]);
      expect(tache(tableau, TypeDeTache.lotsExpires), isNull);
      expect(tache(tableau, TypeDeTache.peremptionUrgente), isNotNull);
    });

    test("3 et 7 jours sont urgents, 15 et 30 proches, 60 et 90 lointains", () {
      final tableau = generer([
        declinaison("A", [lot("a", jours: 3, d: "A"), lot("b", jours: 7, d: "A")]),
        declinaison("B", [lot("c", jours: 15, d: "B")]),
        declinaison("C", [lot("d", jours: 30, d: "C")]),
        declinaison("D", [lot("e", jours: 60, d: "D")]),
        declinaison("E", [lot("f", jours: 90, d: "E")]),
        declinaison("F", [lot("g", jours: 91, d: "F")]),
      ]);
      expect(tache(tableau, TypeDeTache.peremptionUrgente)!.declinaisonIds, ["A"]);
      expect(tache(tableau, TypeDeTache.peremptionProche)!.declinaisonIds, ["B", "C"]);
      expect(tache(tableau, TypeDeTache.peremptionLointaine)!.declinaisonIds, ["D", "E"]);
    });

    test("deux lots du meme produit comptent une fois mais cumulent la perte", () {
      final tableau = generer([
        declinaison("A", [lot("a", jours: 2, stock: 4, cout: 100), lot("b", jours: 5, stock: 6)]),
      ]);
      final urgente = tache(tableau, TypeDeTache.peremptionUrgente)!;
      expect(urgente.nombre, 1);
      expect(urgente.perteEstimee, const Montant(1000));
    });

    test("la perte exposee exclut les lots a plus de 30 jours", () {
      final tableau = generer([
        declinaison("A", [lot("a", jours: 10, stock: 1, cout: 100), lot("b", jours: 60, stock: 5)]),
      ]);
      expect(tableau.perteExposee, const Montant(100));
    });

    test("un lot sans stock est ignore", () {
      final tableau = generer([declinaison("A", [lot("a", jours: -5, stock: 0)], total: 3)]);
      expect(tache(tableau, TypeDeTache.lotsExpires), isNull);
    });

    test("un cout inconnu rend la perte incomplete", () {
      final tableau = generer([declinaison("A", [lot("a", jours: -1, cout: null)])]);
      expect(tableau.coutsIncomplets, isTrue);
      expect(tache(tableau, TypeDeTache.lotsExpires)!.perteEstimee, isNull);
    });

    test("un produit au poids : 2500 g a 1800 F le kilo valent 4500 F", () {
      final tableau = generer([
        declinaison("A", [lot("a", jours: -1, stock: 2500, cout: 1800)], diviseur: 1000),
      ]);
      expect(tableau.perteExposee, const Montant(4500));
    });

    test("le vendeur ne voit aucun montant d'achat", () {
      final tableau = generer([declinaison("A", [lot("a", jours: -1, cout: null)])], couts: false);
      expect(tableau.perteExposee, isNull);
      expect(tableau.coutsIncomplets, isFalse);
      expect(tache(tableau, TypeDeTache.lotsExpires)!.perteEstimee, isNull);
      expect(tache(tableau, TypeDeTache.lotsExpires)!.nombre, 1);
    });

    test("rupture : stock nul mais deja recu, pas un produit jamais recu", () {
      final tableau = generer([
        declinaison("A", [lot("a", stock: 0)], total: 0),
        declinaison("B", const [], total: 0),
      ]);
      expect(tache(tableau, TypeDeTache.ruptures)!.declinaisonIds, ["A"]);
    });

    test("stock negatif : anomalie et non rupture", () {
      final tableau = generer([declinaison("A", [lot("a", stock: -2)], total: -2)]);
      expect(tache(tableau, TypeDeTache.anomaliesDeStock)!.declinaisonIds, ["A"]);
      expect(tache(tableau, TypeDeTache.ruptures), isNull);
    });

    test("un lot negatif compense par un autre reste une anomalie", () {
      final tableau = generer([
        declinaison("A", [lot("a", stock: -2), lot("b", stock: 5)], total: 3),
      ]);
      expect(tache(tableau, TypeDeTache.anomaliesDeStock), isNotNull);
    });

    test("stock bas : sous le seuil mais positif", () {
      final tableau = generer([
        declinaison("A", [lot("a", stock: 3)], seuil: 5),
        declinaison("B", [lot("b", stock: 6)], seuil: 5),
        declinaison("C", [lot("c", stock: 5)], seuil: 5),
        declinaison("D", [lot("d", stock: 3)]),
      ]);
      expect(tache(tableau, TypeDeTache.stockBas)!.declinaisonIds, ["A", "C"]);
    });

    test("les taches sont triees par priorite et comptees dans les alertes", () {
      final tableau = generer([
        declinaison("A", [lot("a", stock: 3)], seuil: 5),
        declinaison("B", [lot("b", jours: 60)]),
        declinaison("C", [lot("c", jours: 4)]),
        declinaison("D", [lot("d", jours: -2)]),
      ]);
      expect(tableau.taches.map((t) => t.type).toList(), [
        TypeDeTache.lotsExpires,
        TypeDeTache.peremptionUrgente,
        TypeDeTache.stockBas,
        TypeDeTache.peremptionLointaine,
      ]);
      expect(tableau.indicateurs.nombreDAlertes, 4);
    });

    test("porte le nom de chaque produit pour l'ecran des alertes", () {
      final tableau = generer([
        declinaison("A", [lot("a", stock: 3)], seuil: 5),
        declinaison("B", [lot("b", jours: -2)]),
      ]);
      expect(tableau.libelleDe("A"), "produit A");
      expect(tableau.libelleDe("B"), "produit B");
      expect(tableau.libelleDe("inconnu"), "Produit inconnu");
    });
  });

  group("codes-barres en double", () {
    TacheDuJour? tacheDesDoubles(TableauDeBord tableau) {
      for (final tache in tableau.taches) {
        if (tache.type == TypeDeTache.codesBarresEnDouble) {
          return tache;
        }
      }
      return null;
    }

    test("deux produits avec le meme code forment une tache", () {
      final tableau = generer([
        declinaison("A", const [], codeBarres: "6001"),
        declinaison("B", const [], codeBarres: " 6001 "),
        declinaison("C", const [], codeBarres: "7002"),
      ]);
      expect(tacheDesDoubles(tableau)!.declinaisonIds, ["A", "B"]);
    });

    test("des codes differents ou absents ne signalent rien", () {
      final tableau = generer([
        declinaison("A", const [], codeBarres: "6001"),
        declinaison("B", const [], codeBarres: "7002"),
        declinaison("C", const []),
        declinaison("D", const []),
      ]);
      expect(tacheDesDoubles(tableau), isNull);
    });
  });
}
