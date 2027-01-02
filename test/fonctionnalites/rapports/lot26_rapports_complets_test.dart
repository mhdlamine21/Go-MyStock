import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/depenses/domaine/services/gestionnaire_de_depenses.dart";
import "package:go_mystock/fonctionnalites/rapports/domaine/services/calculateur_de_rapports.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/mode_de_paiement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente_consultee.dart";
import "package:go_mystock/noyau/types/montant.dart";

void main() {
  test("rapports comptent uniquement l'argent encaisse et benefice net = marges - pertes - depenses", () {
    final t = DateTime.utc(2027, 1, 2, 12, 0);
    final ventes = [
      VenteConsultee(
        id: "v1",
        creeLe: t,
        utilisateurId: "u1",
        total: const Montant(10000),
        montantRecu: const Montant(6000),
        modeDePaiement: ModeDePaiement.especes,
        statut: StatutDeVente.validee,
        lignes: const [],
      ),
    ];

    final rapport = CalculateurDeRapports.ventes(
      ventes: ventes,
      debut: DateTime.utc(2027, 1, 1),
      fin: DateTime.utc(2027, 1, 3),
    );
    expect(rapport.total.francs, 6000);

    final benefice = GestionnaireDeDepenses.calculerBeneficeNet(
      marges: const Montant(4000),
      pertes: const Montant(500),
      depenses: const Montant(1200),
    );
    expect(benefice.francs, 2300);
  });
}
