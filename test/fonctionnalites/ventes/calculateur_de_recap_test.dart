import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/ventes/domaine/services/calculateur_de_recap.dart";
import "package:go_mystock/noyau/types/montant.dart";

void main() {
  LigneDuRecap ligne(String vente, int prix, {int quantite = 1, int diviseur = 1}) {
    return LigneDuRecap(
      venteId: vente,
      quantite: quantite,
      diviseurDePrix: diviseur,
      prixUnitaire: Montant(prix),
      prixSouhaite: const Montant(1000),
      coutUnitaire: const Montant(600),
    );
  }

  test("sans vente, tout est a zero", () {
    final recap = CalculateurDeRecap.calculer([]);
    expect(recap.ventesNegociees, 0);
    expect(recap.ventesAPerte, 0);
    expect(recap.ecartTotal.francs, 0);
  });

  test("une vente de deux lignes negociees compte une fois", () {
    final recap = CalculateurDeRecap.calculer([ligne("v1", 900), ligne("v1", 800)]);
    expect(recap.ventesNegociees, 1);
    expect(recap.ecartTotal.francs, 300);
  });

  test("sous le cout, la vente est a perte", () {
    final recap = CalculateurDeRecap.calculer([ligne("v1", 500), ligne("v2", 1000)]);
    expect(recap.ventesAPerte, 1);
  });

  test("au poids, l'ecart suit la quantite vendue", () {
    final recap = CalculateurDeRecap.calculer([ligne("v1", 900, quantite: 500, diviseur: 1000)]);
    expect(recap.ecartTotal.francs, 50);
  });
}
