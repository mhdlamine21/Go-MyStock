import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/facturation/domaine/entites/facture.dart";
import "package:go_mystock/fonctionnalites/facturation/domaine/services/generateur_de_facture.dart";
import "package:go_mystock/noyau/types/montant.dart";

void main() {
  test("genere une facture avec unite, etat de ligne, paye et reste", () {
    final facture = FactureBoutique(
      numero: "F-2027-010",
      nomBoutique: "Boutique Teranga",
      nomClient: "Moussa Fall",
      dateEmission: DateTime.utc(2027, 1, 1),
      montantPaye: const Montant(1500),
      lignes: const [
        LigneDeFacture(
          libelle: "Riz",
          quantite: 2000,
          diviseurDePrix: 1000,
          prixUnitaire: Montant(1000),
          unite: "2 kg",
          etat: "En partie",
        ),
      ],
    );

    expect(facture.total.francs, 2000);
    expect(facture.paye.francs, 1500);
    expect(facture.resteAPayer.francs, 500);

    final texte = GenerateurDeFacture.genererTextePartage(facture).valeurOuNull!;
    expect(texte, contains("2 kg"));
    expect(texte, contains("En partie"));
    expect(texte, contains("Payé"));
    expect(texte, contains("Reste à payer"));
    expect(texte.toLowerCase(), isNot(contains("marge")));
    expect(texte.toLowerCase(), isNot(contains("coût")));

    final html = GenerateurDeFacture.genererHtmlImprimable(facture).valeurOuNull!;
    expect(html, contains("2 kg"));
    expect(html, contains("En partie"));
    expect(html, contains("Reste à payer"));
  });
}
