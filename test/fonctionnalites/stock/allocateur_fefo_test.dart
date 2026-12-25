import "dart:convert";
import "dart:io";

import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/stock/domaine/entites/lot.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/services/allocateur_fefo.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";
import "package:go_mystock/noyau/types/quantite.dart";

final aujourdhui = DateCalendaire(2026, 10, 17);

LotDisponible lotDisponible(
  String id,
  int stock, {
  DateCalendaire? peremption,
  int jourDeReception = 1,
}) {
  final lot = Lot(
    id: id,
    declinaisonId: "declinaison-1",
    numeroDeLot: "L-$id",
    dateDeReception: DateTime.utc(2026, 9, jourDeReception),
    datePeremption: peremption,
  );
  return LotDisponible(lot: lot, stock: Quantite(stock));
}

LotDisponible lotDepuisJson(Map<String, dynamic> donnees) {
  DateCalendaire? peremption;
  final textePeremption = donnees["datePeremption"] as String?;
  if (textePeremption != null) {
    peremption = DateCalendaire.analyser(textePeremption).valeurOuNull;
  }
  final lot = Lot(
    id: donnees["id"] as String,
    declinaisonId: "declinaison-1",
    numeroDeLot: "L-${donnees["id"]}",
    dateDeReception: DateTime.parse(donnees["dateDeReception"] as String),
    datePeremption: peremption,
  );
  return LotDisponible(lot: lot, stock: Quantite(donnees["stock"] as int));
}

void main() {
  group("AllocateurFefo : cas partages avec les cloud functions", () {
    final contenu = File("test/contrats/fefo_cas.json").readAsStringSync();
    final contrat = jsonDecode(contenu) as Map<String, dynamic>;
    final cas = (contrat["cas"] as List<dynamic>).cast<Map<String, dynamic>>();

    for (final unCas in cas) {
      test(unCas["nom"] as String, () {
        final lots = (unCas["lots"] as List<dynamic>)
            .cast<Map<String, dynamic>>()
            .map(lotDepuisJson)
            .toList();
        final resultat = AllocateurFefo.allouer(
          lots: lots,
          demandee: Quantite(unCas["demandee"] as int),
          aujourdhui: DateCalendaire.analyser(unCas["aujourdhui"] as String).valeurOuNull!,
          autoriserLotsExpires: unCas["autoriserLotsExpires"] as bool,
        );
        final attendu = unCas["attendu"] as Map<String, dynamic>;

        final codeErreurAttendu = attendu["erreur"] as String?;
        if (codeErreurAttendu != null) {
          expect(resultat.erreurOuNull?.code, codeErreurAttendu);
          return;
        }

        final plan = resultat.valeurOuNull!;
        final lignesAttendues = (attendu["lignes"] as List<dynamic>).cast<Map<String, dynamic>>();
        expect(plan.lignes.length, lignesAttendues.length);
        for (var index = 0; index < lignesAttendues.length; index++) {
          expect(plan.lignes[index].lotId, lignesAttendues[index]["lotId"]);
          expect(plan.lignes[index].quantite.unites, lignesAttendues[index]["quantite"]);
        }
        expect(plan.depassement.unites, attendu["depassement"]);
        expect(plan.lotDuDepassementId, attendu["lotDuDepassementId"]);
        expect(
          plan.lotsExpiresIgnores.map((lotDisponible) => lotDisponible.lot.id).toList(),
          attendu["lotsExpiresIgnores"],
        );
        expect(plan.estBloqueParPeremption, attendu["estBloqueParPeremption"]);
      });
    }
  });

  group("AllocateurFefo : proprietes", () {
    test("la quantite allouee plus le depassement egale toujours la demande", () {
      final lots = [
        lotDisponible("A", 3, peremption: aujourdhui.ajouterJours(20)),
        lotDisponible("B", 4, peremption: aujourdhui.ajouterJours(10)),
        lotDisponible("C", 2),
      ];
      for (var demande = 1; demande <= 15; demande++) {
        final plan = AllocateurFefo.allouer(
          lots: lots,
          demandee: Quantite(demande),
          aujourdhui: aujourdhui,
        ).valeurOuNull!;
        expect(plan.totalAlloue + plan.depassement, Quantite(demande));
      }
    });

    test("ne prend jamais plus que le stock de chaque lot dans lignes", () {
      final lots = [lotDisponible("A", 3, peremption: aujourdhui.ajouterJours(5))];
      final plan = AllocateurFefo.allouer(
        lots: lots,
        demandee: const Quantite(10),
        aujourdhui: aujourdhui,
      ).valeurOuNull!;
      expect(plan.lignes.single.quantite, const Quantite(3));
      expect(plan.depassement, const Quantite(7));
    });

    test("l'ordre des lots fournis ne change pas le resultat", () {
      final lots = [
        lotDisponible("A", 3, peremption: aujourdhui.ajouterJours(20)),
        lotDisponible("B", 4, peremption: aujourdhui.ajouterJours(10)),
        lotDisponible("C", 2),
      ];
      final planDirect = AllocateurFefo.allouer(
        lots: lots,
        demandee: const Quantite(6),
        aujourdhui: aujourdhui,
      ).valeurOuNull!;
      final planInverse = AllocateurFefo.allouer(
        lots: lots.reversed,
        demandee: const Quantite(6),
        aujourdhui: aujourdhui,
      ).valeurOuNull!;
      final identifiantsDirect = planDirect.lignes.map((ligne) => ligne.lotId).toList();
      final identifiantsInverse = planInverse.lignes.map((ligne) => ligne.lotId).toList();
      expect(identifiantsDirect, identifiantsInverse);
    });

    test("lignesAEnregistrer ajoute le depassement au lot designe", () {
      final lots = [lotDisponible("A", 2, peremption: aujourdhui.ajouterJours(5))];
      final plan = AllocateurFefo.allouer(
        lots: lots,
        demandee: const Quantite(5),
        aujourdhui: aujourdhui,
      ).valeurOuNull!;
      final lignes = plan.lignesAEnregistrer;
      expect(lignes.length, 1);
      expect(lignes.single.lotId, "A");
      expect(lignes.single.quantite, const Quantite(5));
    });

    test("lignesAEnregistrer cree une ligne sans lot quand aucun lot n'est utilisable", () {
      final plan = AllocateurFefo.allouer(
        lots: const [],
        demandee: const Quantite(2),
        aujourdhui: aujourdhui,
      ).valeurOuNull!;
      final lignes = plan.lignesAEnregistrer;
      expect(lignes.length, 1);
      expect(lignes.single.lotId, isNull);
      expect(lignes.single.quantite, const Quantite(2));
    });

    test("sans depassement lignesAEnregistrer est identique a lignes", () {
      final lots = [lotDisponible("A", 9, peremption: aujourdhui.ajouterJours(5))];
      final plan = AllocateurFefo.allouer(
        lots: lots,
        demandee: const Quantite(4),
        aujourdhui: aujourdhui,
      ).valeurOuNull!;
      expect(plan.lignesAEnregistrer.length, 1);
      expect(plan.lignesAEnregistrer.single.quantite, const Quantite(4));
    });

    test("refuse une quantite negative", () {
      final resultat = AllocateurFefo.allouer(
        lots: const [],
        demandee: const Quantite(-1),
        aujourdhui: aujourdhui,
      );
      expect(resultat.erreurOuNull?.code, "quantite_invalide");
    });
  });
}
