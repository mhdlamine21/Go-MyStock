import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/stock/domaine/entites/mouvement_de_stock.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/noyau/types/quantite.dart";
import "package:go_mystock/noyau/types/resultat.dart";

Resultat<MouvementDeStock> creerMouvement({
  required TypeDeMouvement type,
  required int variation,
  String? motif,
  String? lotId = "lot-1",
}) {
  return MouvementDeStock.creer(
    id: "mvt-1",
    boutiqueId: "boutique-1",
    emplacementId: "emplacement-1",
    declinaisonId: "declinaison-1",
    lotId: lotId,
    type: type,
    variation: Quantite(variation),
    horodatage: DateTime.utc(2026, 10, 17, 9),
    utilisateurId: "utilisateur-1",
    operationId: "operation-1",
    motif: motif,
  );
}

void main() {
  group("MouvementDeStock", () {
    test("accepte une reception positive sans motif", () {
      final resultat = creerMouvement(type: TypeDeMouvement.reception, variation: 24);
      expect(resultat.estSucces, isTrue);
      expect(resultat.valeurOuNull?.variation, const Quantite(24));
    });

    test("accepte une vente negative sans motif", () {
      expect(creerMouvement(type: TypeDeMouvement.vente, variation: -3).estSucces, isTrue);
    });

    test("refuse une variation nulle", () {
      final resultat = creerMouvement(type: TypeDeMouvement.reception, variation: 0);
      expect(resultat.erreurOuNull?.code, "mouvement_invalide");
    });

    test("refuse une reception negative et une vente positive", () {
      expect(creerMouvement(type: TypeDeMouvement.reception, variation: -1).estEchec, isTrue);
      expect(creerMouvement(type: TypeDeMouvement.vente, variation: 1).estEchec, isTrue);
    });

    test("exige un motif pour une perte, une casse, un don et un ajustement", () {
      expect(creerMouvement(type: TypeDeMouvement.perte, variation: -2).estEchec, isTrue);
      expect(creerMouvement(type: TypeDeMouvement.casse, variation: -2).estEchec, isTrue);
      expect(creerMouvement(type: TypeDeMouvement.don, variation: -2).estEchec, isTrue);
      final ajustement = creerMouvement(type: TypeDeMouvement.ajustementInventaire, variation: 2);
      expect(ajustement.estEchec, isTrue);
    });

    test("refuse un motif compose uniquement d'espaces", () {
      final resultat = creerMouvement(type: TypeDeMouvement.perte, variation: -2, motif: "   ");
      expect(resultat.estEchec, isTrue);
    });

    test("accepte une perte avec motif et nettoie les espaces autour", () {
      final resultat = creerMouvement(
        type: TypeDeMouvement.perte,
        variation: -2,
        motif: "  produit perime  ",
      );
      expect(resultat.valeurOuNull?.motif, "produit perime");
    });

    test("un ajustement d'inventaire peut etre positif ou negatif", () {
      final positif = creerMouvement(
        type: TypeDeMouvement.ajustementInventaire,
        variation: 4,
        motif: "comptage",
      );
      final negatif = creerMouvement(
        type: TypeDeMouvement.ajustementInventaire,
        variation: -4,
        motif: "comptage",
      );
      expect(positif.estSucces, isTrue);
      expect(negatif.estSucces, isTrue);
    });

    test("une annulation de vente remet du stock et exige un motif", () {
      final sansMotif = creerMouvement(type: TypeDeMouvement.annulationDeVente, variation: 2);
      expect(sansMotif.estEchec, isTrue);
      final resultat = creerMouvement(
        type: TypeDeMouvement.annulationDeVente,
        variation: 2,
        motif: "erreur de saisie",
      );
      expect(resultat.estSucces, isTrue);
    });
  });
}
