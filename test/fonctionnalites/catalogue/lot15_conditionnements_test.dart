import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/conditionnement.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/catalogue/donnees/depot_de_conditionnements_local.dart";

import "../../aide_base_en_memoire.dart";
import "../../aides/depots_en_memoire.dart";

void main() {
  test("convertit sacs et cartons en unites de base", () {
    const sac = Conditionnement(
      id: "c1",
      declinaisonId: "d1",
      nom: "sac",
      quantiteEnBase: 50000,
    );
    expect(sac.versUnitesDeBase(3), 150000);
    expect(sac.libelleComplet(UniteDeBase.gramme), "1 sac = 50 kg");

    const carton = Conditionnement(
      id: "c2",
      declinaisonId: "d2",
      nom: "carton",
      quantiteEnBase: 12,
    );
    expect(carton.versUnitesDeBase(2), 24);
    expect(carton.libelleComplet(UniteDeBase.piece), "1 carton = 12 pièces");
  });

  test("enregistre et liste les conditionnements par produit", () async {
    final base = creerBaseEnMemoire();
    addTearDown(base.close);
    await preparerCatalogue(base);
    final depot = DepotDeConditionnementsLocal(base, GenerateurSequentiel());

    final id = await depot.ajouter(
      declinaisonId: DECLINAISON_TEST,
      nom: "carton",
      quantiteEnBase: 24,
    );
    expect(id, isNotNull);

    final liste = await depot.lister(DECLINAISON_TEST);
    expect(liste.single.nom, "carton");
    expect(liste.single.quantiteEnBase, 24);

    await depot.supprimer(id!);
    expect(await depot.lister(DECLINAISON_TEST), isEmpty);
  });
}
