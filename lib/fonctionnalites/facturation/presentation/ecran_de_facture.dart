import "package:flutter/material.dart";
import "package:flutter/services.dart";

import "package:go_mystock/fonctionnalites/facturation/domaine/entites/facture.dart";
import "package:go_mystock/fonctionnalites/facturation/domaine/services/generateur_de_facture.dart";
import "package:go_mystock/noyau/composants/pastille_statut.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";

// apercu et partage de la facture : aucun cout ni marge n'apparait ici
class EcranDeFacture extends StatelessWidget {
  const EcranDeFacture({super.key, required this.facture});

  final FactureBoutique facture;

  Future<void> _copier(BuildContext context, String? contenu, String messageOk) async {
    if (contenu == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Impossible de générer la facture.")),
      );
      return;
    }
    await Clipboard.setData(ClipboardData(text: contenu));
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(messageOk)));
  }

  String _date(DateTime date) {
    final jour = date.day.toString().padLeft(2, "0");
    final mois = date.month.toString().padLeft(2, "0");
    return "$jour/$mois/${date.year}";
  }

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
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
                    "Facture n° ${facture.numero} · ${_date(facture.dateEmission)}",
                    style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
                  ),
                  Text(
                    "Client : ${facture.nomClient}",
                    style: JetonsTypographie.corps.copyWith(color: jetons.texte),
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
            FilledButton.icon(
              onPressed: () {
                final texte = GenerateurDeFacture.genererTextePartage(facture).valeurOuNull;
                _copier(context, texte, "Facture copiée pour partage");
              },
              icon: const Icon(Icons.share_outlined),
              label: const Text("Copier pour partager"),
            ),
            const SizedBox(height: ESPACE_8),
            OutlinedButton.icon(
              onPressed: () {
                final html = GenerateurDeFacture.genererHtmlImprimable(facture).valeurOuNull;
                _copier(context, html, "Facture HTML copiée (impression / PDF)");
              },
              icon: const Icon(Icons.print_outlined),
              label: const Text("Copier pour imprimer / PDF"),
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
