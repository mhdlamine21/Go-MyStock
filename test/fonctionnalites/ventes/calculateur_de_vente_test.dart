import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/ventes/domaine/entites/erreurs_de_vente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/ligne_de_panier.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/remise.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/services/calculateur_de_vente.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

LigneDePanier ligne(int prix, int quantite, {int diviseur = 1}) {
  return LigneDePanier(
    declinaisonId: "d",
    libelle: "produit",
    quantite: Quantite(quantite),
    prixUnitaire: Montant(prix),
    diviseurDePrix: diviseur,
  );
}

void main() {
  group("CalculateurDeVente", () {
    test("additionne les lignes sans remise", () {
      final resultat = CalculateurDeVente.calculer(lignes: [ligne(3500, 2), ligne(500, 7)]);
      final totaux = resultat.valeurOuNull!;
      expect(totaux.sousTotal, const Montant(10500));
      expect(totaux.total, const Montant(10500));
      expect(totaux.remiseMontant, Montant.zero);
    });

    test("un produit au poids : 2500 g a 1800 F le kilo font 4500 F", () {
      final resultat = CalculateurDeVente.calculer(lignes: [ligne(1800, 2500, diviseur: 1000)]);
      expect(resultat.valeurOuNull!.total, const Montant(4500));
    });

    test("remise de 10 % sur 10 500 : total 9 450", () {
      final resultat = CalculateurDeVente.calculer(
        lignes: [ligne(3500, 3)],
        remise: const RemiseEnPourcentage(10),
      );
      final totaux = resultat.valeurOuNull!;
      expect(totaux.remiseMontant, const Montant(1050));
      expect(totaux.total, const Montant(9450));
      expect(totaux.remisePourcentage, 10);
    });

    test("remise en montant", () {
      final resultat = CalculateurDeVente.calculer(
        lignes: [ligne(3500, 3)],
        remise: const RemiseEnMontant(Montant(500)),
      );
      final totaux = resultat.valeurOuNull!;
      expect(totaux.total, const Montant(10000));
      expect(totaux.remisePourcentage, isNull);
    });

    test("refuse un pourcentage hors de 0 a 100", () {
      for (final pourcentage in [-1, 101]) {
        final resultat = CalculateurDeVente.calculer(
          lignes: [ligne(1000, 1)],
          remise: RemiseEnPourcentage(pourcentage),
        );
        expect(resultat.erreurOuNull, isA<RemiseInvalide>());
      }
    });

    test("refuse une remise negative ou superieure au total", () {
      final negative = CalculateurDeVente.calculer(
        lignes: [ligne(1000, 1)],
        remise: const RemiseEnMontant(Montant(-1)),
      );
      final trop = CalculateurDeVente.calculer(
        lignes: [ligne(1000, 1)],
        remise: const RemiseEnMontant(Montant(1001)),
      );
      expect(negative.erreurOuNull, isA<RemiseInvalide>());
      expect(trop.erreurOuNull, isA<RemiseInvalide>());
    });

    test("une remise egale au total est acceptee", () {
      final resultat = CalculateurDeVente.calculer(
        lignes: [ligne(1000, 1)],
        remise: const RemiseEnMontant(Montant(1000)),
      );
      expect(resultat.valeurOuNull!.total, Montant.zero);
    });
  });
}
