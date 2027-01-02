import "dart:convert";
import "dart:io";
import "dart:typed_data";

import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/scan/domaine/services/codes_qr.dart";
import "package:go_mystock/fonctionnalites/scan/donnees/generateur_d_etiquettes_pdf.dart";

void main() {
  test("genere et reconnait les QR codes produit et lot", () {
    final codeProduit = creerCodeProduitQr("ab12-cd34-ef56");
    expect(codeProduit, startsWith("GMS-PRD-"));
    expect(extraireLotIdDepuisQr(codeProduit), isNull);

    final qrLot = creerQrDeLot("lot-99");
    expect(qrLot, "GMS-LOT:lot-99");
    expect(extraireLotIdDepuisQr(qrLot), "lot-99");
    expect(extraireLotIdDepuisQr("6001234567890"), isNull);
  });

  test("genere un PDF d'etiquettes QR sans prix", () async {
    final reguliere = File("ressources/polices/Inter-Regular.otf").readAsBytesSync();
    final gras = File("ressources/polices/Inter-Bold.otf").readAsBytesSync();

    final octets = await genererPdfEtiquettes(
      [
        EtiquetteQr(
          nom: "Riz parfumé",
          code: creerQrDeLot("lot-1"),
          numeroDeLot: "L-20270102-01",
        ),
      ],
      policeReguliere: ByteData.sublistView(reguliere),
      policeGras: ByteData.sublistView(gras),
    );
    expect(octets.length, greaterThan(1000));
    expect(latin1.decode(octets.take(5).toList()), "%PDF-");
  });
}
