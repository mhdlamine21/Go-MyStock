import "package:flutter/material.dart";

import "package:go_mystock/fonctionnalites/ventes/domaine/entites/ligne_de_panier.dart";
import "package:go_mystock/fonctionnalites/ventes/presentation/fenetre_d_article.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

class BoutonDePrix extends StatelessWidget {
  const BoutonDePrix({
    super.key,
    required this.ligne,
    required this.surPrix,
    this.surQuantite,
    this.surTotal,
  });

  final LigneDePanier ligne;
  final ValueChanged<Montant> surPrix;
  final ValueChanged<Quantite>? surQuantite;
  final void Function(Quantite, Montant)? surTotal;

  @override
  Widget build(BuildContext context) {
    final reference = ligne.uniteDeBase.uniteDePrix;
    final uniteAffichee = ligne.reglage?.unitePrix ?? reference;
    var parUnite = "";
    if (ligne.diviseurDePrix != 1) {
      parUnite = " / ${uniteAffichee.symbole}";
    }
    var libelle = "Saisir le prix$parUnite";
    if (!ligne.prixASaisir) {
      final converti = reference.convertirPrix(ligne.prixUnitaire.francs, uniteAffichee);
      final montantAffiche = Montant(converti ?? ligne.prixUnitaire.francs);
      libelle = "Prix : ${montantAffiche.formater()}$parUnite";
    }
    final convenu = ligne.totalConvenu;
    if (convenu != null) {
      libelle = "Client paie : ${convenu.formater()}";
    }
    final souhaite = ligne.prixSouhaite;
    String? texteSouhaite;
    if (souhaite != null) {
      final converti = reference.convertirPrix(souhaite.francs, uniteAffichee);
      final montantSouhaite = Montant(converti ?? souhaite.francs);
      texteSouhaite = "Souhaité : ${montantSouhaite.formater()}$parUnite";
    }
    return Wrap(
      spacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        OutlinedButton(onPressed: () => _saisir(context), child: Text(libelle)),
        if (texteSouhaite != null) Text(texteSouhaite),
      ],
    );
  }

  Future<void> _saisir(BuildContext context) async {
    final saisie = await showDialog<SaisieDArticle>(
      context: context,
      builder: (_) => FenetreDArticle(ligne: ligne),
    );
    if (saisie != null) {
      final total = saisie.total;
      if (total != null && surTotal != null) {
        surTotal!(saisie.quantite, total);
      } else {
        surQuantite?.call(saisie.quantite);
        surPrix(saisie.prix);
      }
    }
  }
}
