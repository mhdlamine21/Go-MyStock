import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/cloture/domaine/entites/cloture_de_caisse.dart";
import "package:go_mystock/fonctionnalites/cloture/donnees/depot_de_clotures_local.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";
import "package:go_mystock/noyau/types/montant.dart";

import "../../aide_base_en_memoire.dart";

void main() {
  late BaseLocale base;
  late DepotDeCloturesLocal depot;
  final jour = DateCalendaire(2026, 10, 23);

  ClotureDeCaisse cloture(String id, int comptees, DateTime creeLe, {String? note}) {
    return ClotureDeCaisse(
      id: id,
      boutiqueId: BOUTIQUE_TEST,
      emplacementId: EMPLACEMENT_TEST,
      utilisateurId: "utilisateur-1",
      jour: jour,
      nombreDeVentes: 3,
      totalDesVentes: const Montant(10000),
      fondDeCaisse: const Montant(1000),
      especesAttendues: const Montant(8000),
      especesComptees: Montant(comptees),
      creeLe: creeLe,
      note: note,
    );
  }

  setUp(() async {
    base = creerBaseEnMemoire();
    await preparerCatalogue(base);
    depot = DepotDeCloturesLocal(base);
  });

  tearDown(() async {
    await base.close();
  });

  group("DepotDeCloturesLocal", () {
    test("rend null quand le jour n'a pas ete cloture", () async {
      final resultat = await depot.dernierePourLeJour(boutiqueId: BOUTIQUE_TEST, jour: jour);
      expect(resultat, isNull);
    });

    test("relit une cloture avec ses montants, son ecart et sa note", () async {
      await depot.enregistrer(cloture("c1", 7500, DateTime.utc(2026, 10, 23, 18), note: "ok"));
      final lue = await depot.dernierePourLeJour(boutiqueId: BOUTIQUE_TEST, jour: jour);
      expect(lue!.especesAttendues, const Montant(8000));
      expect(lue.especesComptees, const Montant(7500));
      expect(lue.ecart, const Montant(-500));
      expect(lue.fondDeCaisse, const Montant(1000));
      expect(lue.nombreDeVentes, 3);
      expect(lue.jour, jour);
      expect(lue.note, "ok");
    });

    test("la plus recente du jour fait foi", () async {
      await depot.enregistrer(cloture("c1", 7000, DateTime.utc(2026, 10, 23, 17)));
      await depot.enregistrer(cloture("c2", 8000, DateTime.utc(2026, 10, 23, 19)));
      final lue = await depot.dernierePourLeJour(boutiqueId: BOUTIQUE_TEST, jour: jour);
      expect(lue!.id, "c2");
    });

    test("un autre jour ou une autre boutique ne voit rien", () async {
      await depot.enregistrer(cloture("c1", 7000, DateTime.utc(2026, 10, 23, 17)));
      final lendemain = DateCalendaire(2026, 10, 24);
      expect(await depot.dernierePourLeJour(boutiqueId: BOUTIQUE_TEST, jour: lendemain), isNull);
      expect(await depot.dernierePourLeJour(boutiqueId: "autre", jour: jour), isNull);
    });

    test("listerEntre garde les jours demandes, les plus recents d'abord", () async {
      Future<void> ajouter(String id, DateCalendaire jourDeCloture, int heure) {
        final base = cloture(id, 8000, DateTime.utc(2026, 10, jourDeCloture.jour, heure));
        return depot.enregistrer(
          ClotureDeCaisse(
            id: base.id,
            boutiqueId: base.boutiqueId,
            emplacementId: base.emplacementId,
            utilisateurId: base.utilisateurId,
            jour: jourDeCloture,
            nombreDeVentes: base.nombreDeVentes,
            totalDesVentes: base.totalDesVentes,
            fondDeCaisse: base.fondDeCaisse,
            especesAttendues: base.especesAttendues,
            especesComptees: base.especesComptees,
            creeLe: base.creeLe,
          ),
        );
      }

      await ajouter("c20", DateCalendaire(2026, 10, 20), 18);
      await ajouter("c22a", DateCalendaire(2026, 10, 22), 17);
      await ajouter("c22b", DateCalendaire(2026, 10, 22), 19);
      await ajouter("c25", DateCalendaire(2026, 10, 25), 18);
      final lues = await depot.listerEntre(
        boutiqueId: BOUTIQUE_TEST,
        premierJour: DateCalendaire(2026, 10, 21),
        dernierJour: DateCalendaire(2026, 10, 24),
      );
      expect(lues.map((cloture) => cloture.id), ["c22b", "c22a"]);
      final autreBoutique = await depot.listerEntre(
        boutiqueId: "autre",
        premierJour: DateCalendaire(2026, 10, 1),
        dernierJour: DateCalendaire(2026, 10, 31),
      );
      expect(autreBoutique, isEmpty);
    });
  });
}
