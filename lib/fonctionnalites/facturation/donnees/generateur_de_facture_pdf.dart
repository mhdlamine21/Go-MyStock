import "package:flutter/services.dart";
import "package:pdf/pdf.dart";
import "package:pdf/widgets.dart" as pw;

import "package:go_mystock/fonctionnalites/facturation/domaine/entites/facture.dart";

// genere un vrai fichier PDF hors ligne avec la police Inter (accents francais inclus)
// aucun cout d'achat ni marge n'apparait sur la facture
Future<Uint8List> genererPdfFacture(
  FactureBoutique facture, {
  ByteData? policeReguliere,
  ByteData? policeGras,
}) async {
  final reguliereData =
      policeReguliere ?? await rootBundle.load("ressources/polices/Inter-Regular.otf");
  final grasData = policeGras ?? await rootBundle.load("ressources/polices/Inter-Bold.otf");

  final policeNormale = pw.Font.ttf(reguliereData);
  final policeEnGras = pw.Font.ttf(grasData);
  final theme = pw.ThemeData.withFont(base: policeNormale, bold: policeEnGras);

  final document = pw.Document(theme: theme);
  final dateHeure = formaterDateHeureFacture(facture.dateEmission);
  final caissier = libelleCaissier(facture);

  document.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(28),
      build: (contexte) {
        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Text(
              facture.nomBoutique,
              style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
            ),
            if ((facture.telephoneBoutique ?? "").trim().isNotEmpty)
              pw.Text(
                "Téléphone : ${facture.telephoneBoutique!.trim()}",
                style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey700),
              ),
            pw.SizedBox(height: 12),
            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey400),
                borderRadius: pw.BorderRadius.circular(4),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    "Facture n° ${facture.numero}",
                    style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
                  ),
                  pw.SizedBox(height: 3),
                  pw.Text("Date et heure : $dateHeure"),
                  pw.Text("Client : ${facture.nomClient}"),
                  if (caissier != null) pw.Text("Encaissé par : $caissier"),
                ],
              ),
            ),
            pw.SizedBox(height: 16),
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300),
              columnWidths: const {
                0: pw.FlexColumnWidth(3),
                1: pw.FlexColumnWidth(1.5),
                2: pw.FlexColumnWidth(1.5),
                3: pw.FlexColumnWidth(1.5),
                4: pw.FlexColumnWidth(1.3),
              },
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                  children: [
                    _cellule("Article", gras: true),
                    _cellule("Quantité", gras: true),
                    _cellule("Prix unitaire", gras: true, droite: true),
                    _cellule("Total", gras: true, droite: true),
                    _cellule("État", gras: true),
                  ],
                ),
                for (final ligne in facture.lignes)
                  pw.TableRow(
                    children: [
                      _cellule(ligne.libelle),
                      _cellule(_uniteAffichee(ligne)),
                      _cellule(ligne.prixUnitaire.formater(), droite: true),
                      _cellule(ligne.totalLigne.formater(), droite: true),
                      _cellule(ligne.etat),
                    ],
                  ),
              ],
            ),
            pw.SizedBox(height: 16),
            pw.Align(
              alignment: pw.Alignment.centerRight,
              child: pw.Container(
                width: 240,
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                  children: [
                    if (facture.remise.francs > 0) ...[
                      _ligneTotal("Sous-total", facture.sousTotal.formater()),
                      _ligneTotal("Remise", "-${facture.remise.formater()}"),
                    ],
                    pw.Divider(),
                    _ligneTotal("TOTAL", facture.total.formater(), gras: true),
                    _ligneTotal("Payé", facture.paye.formater()),
                    if (facture.resteAPayer.francs > 0)
                      _ligneTotal("Reste à payer", facture.resteAPayer.formater(), gras: true),
                  ],
                ),
              ),
            ),
            pw.Spacer(),
            pw.Center(
              child: pw.Text(
                "Merci de votre confiance.",
                style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
              ),
            ),
          ],
        );
      },
    ),
  );

  return document.save();
}

String formaterDateHeureFacture(DateTime date) {
  final local = date.toLocal();
  final jour = local.day.toString().padLeft(2, "0");
  final mois = local.month.toString().padLeft(2, "0");
  final heure = local.hour.toString().padLeft(2, "0");
  final minute = local.minute.toString().padLeft(2, "0");
  return "$jour/$mois/${local.year} à $heure h $minute";
}

String? libelleCaissier(FactureBoutique facture) {
  final nom = facture.nomCaissier?.trim() ?? "";
  final role = facture.roleCaissier?.trim() ?? "";
  if (nom.isEmpty) {
    return null;
  }
  if (role.isNotEmpty) {
    return "$nom ($role)";
  }
  return nom;
}

String _uniteAffichee(LigneDeFacture ligne) {
  if (ligne.unite.trim().isNotEmpty) {
    return ligne.unite.trim();
  }
  return "${ligne.quantite}";
}

pw.Widget _cellule(String texte, {bool gras = false, bool droite = false}) {
  var style = const pw.TextStyle(fontSize: 10);
  if (gras) {
    style = pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold);
  }
  var alignement = pw.TextAlign.left;
  if (droite) {
    alignement = pw.TextAlign.right;
  }
  return pw.Padding(
    padding: const pw.EdgeInsets.all(6),
    child: pw.Text(texte, style: style, textAlign: alignement),
  );
}

pw.Widget _ligneTotal(String libelle, String valeur, {bool gras = false}) {
  var style = const pw.TextStyle(fontSize: 11);
  if (gras) {
    style = pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold);
  }
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 2),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(libelle, style: style),
        pw.Text(valeur, style: style),
      ],
    ),
  );
}
