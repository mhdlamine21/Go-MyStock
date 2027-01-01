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
    var parUnite = "";
    if (ligne.diviseurDePrix != 1) {
      parUnite = " / ${ligne.uniteDeBase.uniteDePrix.symbole}";
    }
    var libelle = "Saisir le prix$parUnite";
    if (!ligne.prixASaisir) {
      libelle = "Prix : ${ligne.prixUnitaire.formater()}$parUnite";
    }
    final convenu = ligne.totalConvenu;
    if (convenu != null) {
      libelle = "Client paie : ${convenu.formater()}";
    }
    final souhaite = ligne.prixSouhaite;
    return Wrap(
      spacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        OutlinedButton(onPressed: () => _saisir(context), child: Text(libelle)),
        if (souhaite != null) Text("Souhaité : ${souhaite.formater()}$parUnite"),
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
