import "package:flutter/material.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/ligne_de_stock_produit.dart";
import "package:go_mystock/noyau/composants/icone_go_mystock.dart";
import "package:go_mystock/noyau/composants/nom_icone.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";

// menu d'un produit : ne propose que ce que le role a le droit de faire
class FeuilleDActionsDeProduit extends StatelessWidget {
  const FeuilleDActionsDeProduit({
    super.key,
    required this.produit,
    this.surReception,
    this.surPerte,
    this.surInventaire,
    this.surModification,
  });

  final LigneDeStockProduit produit;
  final VoidCallback? surReception;
  final VoidCallback? surPerte;
  final VoidCallback? surInventaire;
  final VoidCallback? surModification;

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    final reception = surReception;
    final perte = surPerte;
    final inventaire = surInventaire;
    final modification = surModification;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(ESPACE_16, ESPACE_8, ESPACE_16, ESPACE_16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              produit.libelle,
              style: JetonsTypographie.titre2.copyWith(color: jetons.texte),
            ),
            const SizedBox(height: ESPACE_8),
            if (reception != null)
              _action(context, NomIcone.reception, "Réceptionner de la marchandise", reception),
            if (perte != null)
              _action(context, NomIcone.perte, "Déclarer une perte, une casse ou un don", perte),
            if (inventaire != null)
              _action(context, NomIcone.inventaire, "Compter le stock", inventaire),
            if (modification != null)
              _action(context, NomIcone.modifier, "Modifier ou archiver le produit", modification),
          ],
        ),
      ),
    );
  }

  Widget _action(BuildContext context, NomIcone icone, String libelle, VoidCallback action) {
    final jetons = context.jetons;
    return ListTile(
      minTileHeight: 56,
      leading: IconeGoMyStock(icone, couleur: jetons.primaireTexte),
      title: Text(libelle),
      onTap: () {
        Navigator.of(context).pop();
        action();
      },
    );
  }
}
