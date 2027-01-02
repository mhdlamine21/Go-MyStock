import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/conditionnement.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";

void main() {
  test("modeles rapides disponibles par type de produit", () {
    expect(Conditionnement.modelesPour(UniteDeBase.gramme).length, 2);
    expect(Conditionnement.modelesPour(UniteDeBase.piece).length, 3);
    expect(Conditionnement.modelesPour(UniteDeBase.millilitre).length, 2);
    expect(Conditionnement.modelesPour(UniteDeBase.centimetre).length, 1);
  });

  test("formate le stock en sacs et kilos et garde le prix propre de l'emballage", () {
    const sac = Conditionnement(
      id: "c1",
      declinaisonId: "d1",
      nom: "sac",
      quantiteEnBase: 50000,
      prixDeVente: 22000,
    );

    // 12 sacs (600 kg) + 15 kg = 615 000 g
    expect(
      Conditionnement.formaterStock(
        stockEnBase: 615000,
        unite: UniteDeBase.gramme,
        emballages: const [sac],
      ),
      "12 sacs et 15 kg",
    );

    // vendre 2 kg au detail entame un sac automatiquement (613 kg = 12 sacs et 13 kg)
    expect(
      Conditionnement.formaterStock(
        stockEnBase: 613000,
        unite: UniteDeBase.gramme,
        emballages: const [sac],
      ),
      "12 sacs et 13 kg",
    );

    expect(sac.libelleComplet(UniteDeBase.gramme), "1 sac = 50 kg · 22000 F");
  });
}
