import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/ventes/presentation/formatage_d_historique.dart";
import "package:go_mystock/noyau/types/quantite.dart";

void main() {
  test("l'historique suit l'unite du produit", () {
    expect(
      FormatageDHistorique.quantite(const Quantite(1500), 1000, UniteDeBase.millilitre),
      "1,5 L",
    );
    expect(
      FormatageDHistorique.quantite(const Quantite(250), 100, UniteDeBase.centimetre),
      "2,5 m",
    );
  });
}
