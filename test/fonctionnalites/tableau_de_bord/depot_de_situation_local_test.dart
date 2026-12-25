import "package:drift/drift.dart" hide isNull;
import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/fonctionnalites/tableau_de_bord/donnees/depot_de_situation_local.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/mode_de_paiement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";
import "package:go_mystock/noyau/types/quantite.dart";

import "../../aide_base_en_memoire.dart";

void main() {
  late BaseLocale base;
  late DepotDeSituationLocal depot;
  final jour = DateCalendaire(2026, 10, 18);

  Future<void> ajouterVente(String id, DateTime creeLe, int total, StatutDeVente statut) async {
    await base.into(base.ventes).insert(
          VentesCompanion.insert(
            id: id,
            boutiqueId: BOUTIQUE_TEST,
            emplacementId: EMPLACEMENT_TEST,
            utilisateurId: "utilisateur-1",
            creeLe: creeLe,
            sousTotal: total,
            remiseMontant: 0,
            total: total,
            modeDePaiement: ModeDePaiement.especes,
            statut: statut,
          ),
        );
  }

  setUp(() async {
    base = creerBaseEnMemoire();
    await preparerCatalogue(base);
    depot = DepotDeSituationLocal(base);
  });

  tearDown(() async {
    await base.close();
  });

  group("DepotDeSituationLocal", () {
    test("calcule stock par lot, stock total avec mouvements sans lot, et cout", () async {
      await ajouterLot(base, id: "A", datePeremption: "2026-11-01");
      await base.into(base.coutsLots).insert(
            CoutsLotsCompanion.insert(lotId: "A", coutUnitaire: 400),
          );
      final mouvements = [
        creerMouvement(
          id: "m1",
          operationId: "o1",
          type: TypeDeMouvement.reception,
          variation: 10,
          lotId: "A",
        ),
        creerMouvement(
          id: "m2",
          operationId: "o2",
          type: TypeDeMouvement.vente,
          variation: -3,
          lotId: "A",
        ),
        creerMouvement(
          id: "m3",
          operationId: "o3",
          type: TypeDeMouvement.vente,
          variation: -1,
        ),
      ];
      for (final mouvement in mouvements) {
        await base.into(base.mouvementsDeStock).insert(
              MouvementsDeStockCompanion.insert(
                id: mouvement.id,
                boutiqueId: mouvement.boutiqueId,
                emplacementId: mouvement.emplacementId,
                declinaisonId: mouvement.declinaisonId,
                lotId: Value(mouvement.lotId),
                typeDeMouvement: mouvement.type,
                variation: mouvement.variation.unites,
                horodatage: mouvement.horodatage,
                utilisateurId: mouvement.utilisateurId,
                operationId: mouvement.operationId,
              ),
            );
      }

      final situation = await depot.lire(boutiqueId: BOUTIQUE_TEST, jour: jour);
      final declinaison = situation.declinaisons.single;
      expect(declinaison.libelle, "Lait en poudre 400 g Standard");
      expect(declinaison.stockTotal, const Quantite(6));
      expect(declinaison.lots.single.stock, const Quantite(7));
      expect(declinaison.lots.single.coutUnitaire!.francs, 400);
      expect(declinaison.lots.single.lot.datePeremption, DateCalendaire(2026, 11, 1));
      expect(declinaison.diviseurDePrix, 1);
    });

    test("la situation porte le code-barres de chaque declinaison", () async {
      await (base.update(base.declinaisons)..where((table) => table.id.equals(DECLINAISON_TEST)))
          .write(const DeclinaisonsCompanion(codeBarres: Value("6001")));
      final situation = await depot.lire(boutiqueId: BOUTIQUE_TEST, jour: jour);
      expect(situation.declinaisons.single.codeBarres, "6001");
    });

    test("un lot sans cout connu a un cout nul", () async {
      await ajouterLot(base, id: "A");
      final situation = await depot.lire(boutiqueId: BOUTIQUE_TEST, jour: jour);
      expect(situation.declinaisons.single.lots.single.coutUnitaire, isNull);
    });

    test("les produits archives sont exclus", () async {
      await (base.update(base.produits)..where((table) => table.id.equals("produit-1")))
          .write(const ProduitsCompanion(estArchive: Value(true)));
      final situation = await depot.lire(boutiqueId: BOUTIQUE_TEST, jour: jour);
      expect(situation.declinaisons, isEmpty);
    });

    test("ne lit que les ventes validees du jour, pas celles de la veille", () async {
      await ajouterVente("v1", DateTime.utc(2026, 10, 18, 8), 5000, StatutDeVente.validee);
      await ajouterVente("v2", DateTime.utc(2026, 10, 18, 23, 59), 2500, StatutDeVente.validee);
      await ajouterVente("v3", DateTime.utc(2026, 10, 17, 23, 59), 9000, StatutDeVente.validee);
      await ajouterVente("v4", DateTime.utc(2026, 10, 19), 9000, StatutDeVente.validee);
      await ajouterVente("v5", DateTime.utc(2026, 10, 18, 10), 9000, StatutDeVente.annulee);

      final situation = await depot.lire(boutiqueId: BOUTIQUE_TEST, jour: jour);
      expect(situation.ventesDuJour.francs, 7500);
      expect(situation.nombreDeVentesDuJour, 2);
    });
  });
}
