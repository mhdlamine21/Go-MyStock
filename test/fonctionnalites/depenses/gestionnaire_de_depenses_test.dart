import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/depenses/domaine/entites/depense.dart";
import "package:go_mystock/fonctionnalites/depenses/domaine/services/gestionnaire_de_depenses.dart";
import "package:go_mystock/noyau/types/montant.dart";

import "../../aides/depots_en_memoire.dart";

void main() {
  test("calcule le benefice net = marges - pertes - depenses", () {
    final net = GestionnaireDeDepenses.calculerBeneficeNet(
      marges: const Montant(120000),
      pertes: const Montant(15000),
      depenses: const Montant(35000),
    );
    expect(net.francs, 70000);
  });

  test("additionne les depenses par boutique et par categorie", () {
    final gestionnaire = GestionnaireDeDepenses(generateur: GenerateurSequentiel());
    gestionnaire.ajouterDepense(
      boutiqueId: "b-1",
      montant: const Montant(50000),
      categorie: CategorieDepense.loyer,
      date: DateTime.utc(2027, 1, 9),
    );
    gestionnaire.ajouterDepense(
      boutiqueId: "b-1",
      montant: const Montant(10000),
      categorie: CategorieDepense.transport,
      date: DateTime.utc(2027, 1, 9),
    );
    gestionnaire.ajouterDepense(
      boutiqueId: "b-2",
      montant: const Montant(99000),
      categorie: CategorieDepense.loyer,
      date: DateTime.utc(2027, 1, 9),
    );

    expect(gestionnaire.totalPour("b-1").francs, 60000);
    final parCategorie = gestionnaire.totalParCategorie("b-1");
    expect(parCategorie[CategorieDepense.loyer]?.francs, 50000);
    expect(parCategorie[CategorieDepense.transport]?.francs, 10000);
  });

  test("refuse une depense nulle ou negative", () {
    final gestionnaire = GestionnaireDeDepenses(generateur: GenerateurSequentiel());
    final refus = gestionnaire.ajouterDepense(
      boutiqueId: "b-1",
      montant: const Montant(0),
      categorie: CategorieDepense.autre,
      date: DateTime.utc(2027, 1, 9),
    );
    expect(refus.erreurOuNull, isA<DepenseInvalide>());
  });
}
