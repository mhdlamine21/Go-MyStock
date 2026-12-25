import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/stock/domaine/entites/lot.dart";
import "package:go_mystock/fonctionnalites/tableau_de_bord/domaine/cas_d_usage/consulter_tableau_de_bord.dart";
import "package:go_mystock/fonctionnalites/tableau_de_bord/domaine/depots/depot_de_situation.dart";
import "package:go_mystock/fonctionnalites/tableau_de_bord/domaine/entites/situation_de_boutique.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

class DepotDeSituationEnMemoire implements DepotDeSituation {
  DateCalendaire? jourDemande;
  String? boutiqueDemandee;

  @override
  Future<SituationDeBoutique> lire({
    required String boutiqueId,
    required DateCalendaire jour,
  }) async {
    jourDemande = jour;
    boutiqueDemandee = boutiqueId;
    return SituationDeBoutique(
      declinaisons: [
        SituationDeDeclinaison(
          declinaisonId: "A",
          libelle: "Lait",
          stockTotal: const Quantite(4),
          lots: [
            SituationDeLot(
              lot: Lot(
                id: "l1",
                declinaisonId: "A",
                numeroDeLot: "L1",
                dateDeReception: DateTime.utc(2026, 9, 1),
                datePeremption: DateCalendaire(2026, 10, 10),
              ),
              stock: const Quantite(4),
              coutUnitaire: const Montant(500),
            ),
          ],
        ),
      ],
      ventesDuJour: const Montant(15000),
      nombreDeVentesDuJour: 3,
    );
  }
}

void main() {
  late DepotDeSituationEnMemoire depot;
  late ConsulterTableauDeBord cas;

  setUp(() {
    depot = DepotDeSituationEnMemoire();
    cas = ConsulterTableauDeBord(
      depotDeSituation: depot,
      horloge: HorlogeFixe(DateTime.utc(2026, 10, 18, 9)),
    );
  });

  group("ConsulterTableauDeBord", () {
    test("lit la situation du jour de l'horloge pour la boutique demandee", () async {
      await cas.executer(boutiqueId: "boutique-1", role: Role.gerant);
      expect(depot.jourDemande, DateCalendaire(2026, 10, 18));
      expect(depot.boutiqueDemandee, "boutique-1");
    });

    test("le gerant et le magasinier voient la perte chiffree", () async {
      for (final role in [Role.gerant, Role.magasinier]) {
        final tableau = (await cas.executer(boutiqueId: "b", role: role)).valeurOuNull!;
        expect(tableau.perteExposee, const Montant(2000), reason: role.name);
      }
    });

    test("le vendeur voit les alertes mais pas la perte chiffree", () async {
      final tableau = (await cas.executer(boutiqueId: "b", role: Role.vendeur)).valeurOuNull!;
      expect(tableau.perteExposee, isNull);
      expect(tableau.indicateurs.nombreDAlertes, 1);
    });
  });
}
