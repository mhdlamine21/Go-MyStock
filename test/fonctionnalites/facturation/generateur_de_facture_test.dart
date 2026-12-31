import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/facturation/domaine/entites/facture.dart";
import "package:go_mystock/fonctionnalites/facturation/domaine/services/generateur_de_facture.dart";
import "package:go_mystock/noyau/types/montant.dart";

void main() {
  test("genere une facture texte complete avec total et remise", () {
    final facture = FactureBoutique(
      numero: "F-2026-001",
      nomBoutique: "Boutique Teranga",
      telephoneBoutique: "770001122",
      nomClient: "Awa Fall",
      dateEmission: DateTime.utc(2026, 12, 31),
      remise: const Montant(500),
      lignes: const [
        LigneDeFacture(
          libelle: "Riz 50kg",
          quantite: 1,
          prixUnitaire: Montant(22000),
        ),
        LigneDeFacture(
          libelle: "Huile 1L",
          quantite: 2,
          prixUnitaire: Montant(1500),
        ),
      ],
    );

    expect(facture.sousTotal.francs, 25000);
    expect(facture.total.francs, 24500);

    final resultat = GenerateurDeFacture.genererTextePartage(facture);
    expect(resultat.estSucces, isTrue);
    final texte = resultat.valeurOuNull!;
    expect(texte, contains("Boutique Teranga"));
    expect(texte, contains("F-2026-001"));
    expect(texte, contains("31/12/2026"));
    expect(texte, contains("Awa Fall"));
    expect(texte, contains("Riz 50kg"));
    expect(texte, contains("TOTAL"));
  });

  test("genere un html imprimable valide et echappe les caracteres speciaux", () {
    final facture = FactureBoutique(
      numero: "F-2026-002",
      nomBoutique: "Boutique <A&B>",
      nomClient: "Moussa Diop",
      dateEmission: DateTime.utc(2027, 1, 9),
      lignes: const [
        LigneDeFacture(
          libelle: "Lait en poudre",
          quantite: 3,
          prixUnitaire: Montant(3500),
        ),
      ],
    );

    final resultat = GenerateurDeFacture.genererHtmlImprimable(facture);
    expect(resultat.estSucces, isTrue);
    final html = resultat.valeurOuNull!;
    expect(html, contains("Boutique &lt;A&amp;B&gt;"));
    expect(html, contains("09/01/2027"));
    expect(html, contains("10"));
  });

  test("refuse une facture sans lignes ou sans client", () {
    final sansLignes = FactureBoutique(
      numero: "F-003",
      nomBoutique: "Boutique",
      nomClient: "Client",
      dateEmission: DateTime.utc(2026, 12, 31),
      lignes: const [],
    );
    expect(GenerateurDeFacture.genererTextePartage(sansLignes).erreurOuNull, isA<FactureInvalide>());
  });
}
