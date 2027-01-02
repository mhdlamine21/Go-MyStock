import "dart:convert";
import "dart:io";
import "dart:typed_data";

import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/facturation/domaine/entites/facture.dart";
import "package:go_mystock/fonctionnalites/facturation/domaine/services/generateur_de_facture.dart";
import "package:go_mystock/fonctionnalites/facturation/donnees/generateur_de_facture_pdf.dart";
import "package:go_mystock/noyau/types/montant.dart";

void main() {
  test("genere un vrai fichier PDF avec accents francais, heure et caissier", () async {
    final reguliere = File("ressources/polices/Inter-Regular.otf").readAsBytesSync();
    final gras = File("ressources/polices/Inter-Bold.otf").readAsBytesSync();

    final facture = FactureBoutique(
      numero: "F-2027-015",
      nomBoutique: "Épicerie Téranga",
      nomClient: "Aïssatou Diop",
      nomCaissier: "Moussa Fall",
      roleCaissier: "Gérant",
      dateEmission: DateTime.utc(2027, 1, 2, 14, 5),
      montantPaye: const Montant(2000),
      lignes: const [
        LigneDeFacture(
          libelle: "Café moulu déjà prêt (crème brûlée, reçu)",
          quantite: 1000,
          diviseurDePrix: 1000,
          prixUnitaire: Montant(2500),
          unite: "1 kg",
          etat: "Payée",
        ),
      ],
    );

    final octets = await genererPdfFacture(
      facture,
      policeReguliere: ByteData.sublistView(reguliere),
      policeGras: ByteData.sublistView(gras),
    );

    expect(octets.length, greaterThan(1000));
    expect(latin1.decode(octets.take(5).toList()), "%PDF-");

    final texte = GenerateurDeFacture.genererTextePartage(facture).valeurOuNull!;
    expect(texte, contains("14 h 05"));
    expect(texte, contains("Moussa Fall (Gérant)"));
    expect(texte, contains("Payé"));
    expect(texte, contains("Reste à payer"));
    expect(texte, contains("Café moulu"));
    expect(texte.toLowerCase(), isNot(contains("marge")));
  });
}
