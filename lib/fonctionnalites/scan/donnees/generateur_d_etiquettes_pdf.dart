import "package:flutter/services.dart";
import "package:pdf/pdf.dart";
import "package:pdf/widgets.dart" as pw;

// etiquette QR volontairement sans prix
final class EtiquetteQr {
  const EtiquetteQr({
    required this.nom,
    required this.code,
    this.numeroDeLot,
  });

  final String nom;
  final String code;
  final String? numeroDeLot;
}

Future<Uint8List> genererPdfEtiquettes(
  List<EtiquetteQr> etiquettes, {
  ByteData? policeReguliere,
  ByteData? policeGras,
}) async {
  final reguliereData =
      policeReguliere ?? await rootBundle.load("ressources/polices/Inter-Regular.otf");
  final grasData = policeGras ?? await rootBundle.load("ressources/polices/Inter-Bold.otf");

  final theme = pw.ThemeData.withFont(
    base: pw.Font.ttf(reguliereData),
    bold: pw.Font.ttf(grasData),
  );
  final document = pw.Document(theme: theme);

  document.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(20),
      build: (contexte) {
        return [
          pw.Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final etiquette in etiquettes)
                pw.Container(
                  width: 170,
                  padding: const pw.EdgeInsets.all(10),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.grey500),
                    borderRadius: pw.BorderRadius.circular(4),
                  ),
                  child: pw.Column(
                    mainAxisSize: pw.MainAxisSize.min,
                    crossAxisAlignment: pw.CrossAxisAlignment.center,
                    children: [
                      pw.Text(
                        etiquette.nom,
                        textAlign: pw.TextAlign.center,
                        maxLines: 2,
                        style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
                      ),
                      pw.SizedBox(height: 6),
                      pw.BarcodeWidget(
                        barcode: pw.Barcode.qrCode(),
                        data: etiquette.code,
                        width: 72,
                        height: 72,
                      ),
                      pw.SizedBox(height: 6),
                      if (etiquette.numeroDeLot != null && etiquette.numeroDeLot!.isNotEmpty)
                        pw.Text(
                          "Lot : ${etiquette.numeroDeLot}",
                          style: const pw.TextStyle(fontSize: 9),
                        ),
                      pw.Text(
                        etiquette.code,
                        style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey700),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ];
      },
    ),
  );

  return document.save();
}
