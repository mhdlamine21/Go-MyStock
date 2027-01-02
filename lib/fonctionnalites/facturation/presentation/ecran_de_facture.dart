import "dart:typed_data";

import "package:file_picker/file_picker.dart";
import "package:flutter/material.dart";
import "package:printing/printing.dart";

import "package:go_mystock/fonctionnalites/facturation/domaine/entites/facture.dart";
import "package:go_mystock/fonctionnalites/facturation/donnees/generateur_de_facture_pdf.dart";
import "package:go_mystock/noyau/composants/pastille_statut.dart";
import "package:go_mystock/noyau/securite/garde_verrouillage.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";

// apercu et actions PDF (voir, partager, enregistrer, imprimer) : aucun cout ni marge
class EcranDeFacture extends StatefulWidget {
  const EcranDeFacture({super.key, required this.facture});

  final FactureBoutique facture;

  @override
  State<EcranDeFacture> createState() => _EtatEcranDeFacture();
}

class _EtatEcranDeFacture extends State<EcranDeFacture> {
  bool _actionEnCours = false;

  String get _nomFichier {
    final propre = widget.facture.numero.replaceAll(RegExp(r"[^a-zA-Z0-9_-]"), "_");
    return "facture_$propre.pdf";
  }

  Future<Uint8List?> _generer() async {
    try {
      return await genererPdfFacture(widget.facture);
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Impossible de générer le PDF.")),
        );
      }
      return null;
    }
  }

  Future<void> _voir() async {
    if (_actionEnCours) {
      return;
    }
    setState(() => _actionEnCours = true);
    final octets = await _generer();
    if (!mounted) {
      return;
    }
    setState(() => _actionEnCours = false);
    if (octets == null) {
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text("PDF ${widget.facture.numero}")),
          body: PdfPreview(
            build: (_) async => octets,
            pdfFileName: _nomFichier,
            canChangeOrientation: false,
            canChangePageFormat: false,
            canDebug: false,
          ),
        ),
      ),
    );
  }

  Future<void> _partager() async {
    if (_actionEnCours) {
      return;
    }
    setState(() => _actionEnCours = true);
    final octets = await _generer();
    if (!mounted) {
      return;
    }
    setState(() => _actionEnCours = false);
    if (octets == null) {
      return;
    }
    await GardeVerrouillage.executer(
      () => Printing.sharePdf(bytes: octets, filename: _nomFichier),
    );
  }

  Future<void> _enregistrer() async {
    if (_actionEnCours) {
      return;
    }
    setState(() => _actionEnCours = true);
    final octets = await _generer();
    if (!mounted) {
      return;
    }
    setState(() => _actionEnCours = false);
    if (octets == null) {
      return;
    }
    try {
      final chemin = await GardeVerrouillage.executer(
        () => FilePicker.platform.saveFile(
          dialogTitle: "Enregistrer la facture",
          fileName: _nomFichier,
          type: FileType.custom,
          allowedExtensions: const ["pdf"],
          bytes: octets,
        ),
      );
      if (!mounted) {
        return;
      }
      if (chemin != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Facture enregistrée : $_nomFichier")),
        );
      }
    } on Object {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Impossible d'enregistrer le fichier PDF.")),
      );
    }
  }

  Future<void> _imprimer() async {
    if (_actionEnCours) {
      return;
    }
    setState(() => _actionEnCours = true);
    final octets = await _generer();
    if (!mounted) {
      return;
    }
    setState(() => _actionEnCours = false);
    if (octets == null) {
      return;
    }
    await GardeVerrouillage.executer(
      () => Printing.layoutPdf(
        onLayout: (_) async => octets,
        name: _nomFichier,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final facture = widget.facture;
    final jetons = context.jetons;
    final caissier = libelleCaissier(facture);
    VoidCallback? surVoir;
    VoidCallback? surPartager;
    VoidCallback? surEnregistrer;
    VoidCallback? surImprimer;
    if (!_actionEnCours) {
      surVoir = _voir;
      surPartager = _partager;
      surEnregistrer = _enregistrer;
      surImprimer = _imprimer;
    }
    return Scaffold(
      appBar: AppBar(title: Text("Facture ${facture.numero}")),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(ESPACE_16),
          children: [
            Container(
              padding: const EdgeInsets.all(ESPACE_16),
              decoration: BoxDecoration(
                color: jetons.surface,
                borderRadius: BorderRadius.circular(RAYON_CARTE),
                border: Border.all(color: jetons.bordure),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    facture.nomBoutique,
                    style: JetonsTypographie.titre1.copyWith(color: jetons.texte),
                  ),
                  const SizedBox(height: ESPACE_4),
                  Text(
                    "Facture n° ${facture.numero}",
                    style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
                  ),
                  Text(
                    "Date : ${formaterDateHeureFacture(facture.dateEmission)}",
                    style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
                  ),
                  Text(
                    "Client : ${facture.nomClient}",
                    style: JetonsTypographie.corps.copyWith(color: jetons.texte),
                  ),
                  if (caissier != null)
                    Text(
                      "Encaissé par : $caissier",
                      style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
                    ),
                  const Divider(height: ESPACE_24),
                  for (final ligne in facture.lignes) ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ligne.libelle,
                                style: JetonsTypographie.titre3.copyWith(color: jetons.texte),
                              ),
                              Text(
                                "${ligne.unite} · PU ${ligne.prixUnitaire.formater()}",
                                style: JetonsTypographie.corpsPetit
                                    .copyWith(color: jetons.texteDoux),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              ligne.totalLigne.formater(),
                              style: JetonsTypographie.titre3.copyWith(color: jetons.texte),
                            ),
                            const SizedBox(height: ESPACE_4),
                            PastilleStatut(texte: ligne.etat, type: TypeDePastille.succes),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: ESPACE_12),
                  ],
                  const Divider(height: ESPACE_24),
                  if (facture.remise.francs > 0) ...[
                    _ligneTotal("Sous-total", facture.sousTotal.formater(), jetons),
                    _ligneTotal("Remise", "-${facture.remise.formater()}", jetons),
                  ],
                  _ligneTotal("TOTAL", facture.total.formater(), jetons, gras: true),
                  _ligneTotal("Payé", facture.paye.formater(), jetons),
                  if (facture.resteAPayer.francs > 0)
                    _ligneTotal("Reste à payer", facture.resteAPayer.formater(), jetons),
                ],
              ),
            ),
            const SizedBox(height: ESPACE_16),
            Wrap(
              spacing: ESPACE_8,
              runSpacing: ESPACE_8,
              children: [
                FilledButton.icon(
                  onPressed: surVoir,
                  icon: const Icon(Icons.visibility_outlined),
                  label: const Text("Voir"),
                ),
                OutlinedButton.icon(
                  onPressed: surPartager,
                  icon: const Icon(Icons.share_outlined),
                  label: const Text("Partager"),
                ),
                OutlinedButton.icon(
                  onPressed: surEnregistrer,
                  icon: const Icon(Icons.save_alt_outlined),
                  label: const Text("Enregistrer"),
                ),
                OutlinedButton.icon(
                  onPressed: surImprimer,
                  icon: const Icon(Icons.print_outlined),
                  label: const Text("Imprimer"),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _ligneTotal(
    String libelle,
    String valeur,
    JetonsCouleurs jetons, {
    bool gras = false,
  }) {
    var style = JetonsTypographie.corps.copyWith(color: jetons.texte);
    if (gras) {
      style = JetonsTypographie.titre2.copyWith(color: jetons.texte);
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: ESPACE_4),
      child: Row(
        children: [
          Text(libelle, style: style),
          const Spacer(),
          Text(valeur, style: style),
        ],
      ),
    );
  }
}
