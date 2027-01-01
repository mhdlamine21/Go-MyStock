import "package:flutter/material.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/article_de_caisse.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/formatage_de_stock.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/ligne_de_panier.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/mode_de_paiement.dart";
import "package:go_mystock/fonctionnalites/ventes/presentation/bouton_de_prix.dart";
import "package:go_mystock/noyau/composants/icone_go_mystock.dart";
import "package:go_mystock/noyau/composants/nom_icone.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

// resultat de recherche : toute la ligne est cliquable, 56 dp de haut au minimum
class TuileDArticle extends StatelessWidget {
  const TuileDArticle({super.key, required this.article, required this.auClic});

  final ArticleDeCaisse article;
  final VoidCallback auClic;

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    return Semantics(
      button: true,
      label: "Ajouter ${article.libelle}, ${article.prixDeVente.formater()}",
      excludeSemantics: true,
      child: InkWell(
        onTap: auClic,
        borderRadius: BorderRadius.circular(RAYON_CHAMP),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: ESPACE_12, vertical: ESPACE_8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    article.libelle,
                    style: JetonsTypographie.corps.copyWith(color: jetons.texte),
                  ),
                ),
                const SizedBox(width: ESPACE_12),
                Text(
                  article.prixDeVente.formater(),
                  style: JetonsTypographie.titre3.copyWith(color: jetons.primaireTexte),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ligne du panier : nom, total, boutons moins et plus de 48 dp, suppression
class LigneDuPanierTuile extends StatelessWidget {
  const LigneDuPanierTuile({
    super.key,
    required this.ligne,
    required this.pas,
    required this.surChangement,
    required this.surSuppression,
    required this.surPrix,
    required this.surTotal,
    this.surOuverture,
  });

  final LigneDePanier ligne;
  final Quantite pas;
  final ValueChanged<Quantite> surChangement;
  final VoidCallback surSuppression;
  final ValueChanged<Montant> surPrix;
  final void Function(Quantite, Montant) surTotal;
  final VoidCallback? surOuverture;

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    return InkWell(
      onTap: surOuverture,
      borderRadius: BorderRadius.circular(RAYON_CARTE),
      child: Container(
        padding: const EdgeInsets.all(ESPACE_12),
        decoration: BoxDecoration(
          color: jetons.surface,
          borderRadius: BorderRadius.circular(RAYON_CARTE),
          border: Border.all(color: jetons.bordure),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    ligne.libelle,
                    style: JetonsTypographie.titre3.copyWith(color: jetons.texte),
                  ),
                ),
                IconButton(
                  tooltip: "Retirer ${ligne.libelle}",
                  onPressed: surSuppression,
                  icon: IconeGoMyStock(NomIcone.retirer, couleur: jetons.erreur),
                ),
              ],
            ),
            BoutonDePrix(
              ligne: ligne,
              surPrix: surPrix,
              surQuantite: surChangement,
              surTotal: surTotal,
            ),
            Row(
              children: [
                IconButton.outlined(
                  tooltip: "Diminuer la quantité",
                  onPressed: () => surChangement(Quantite(ligne.quantite.unites - pas.unites)),
                  icon: Icon(Icons.remove, color: jetons.texte),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: ESPACE_12),
                  child: Text(
                    FormatageDeStock.quantite(ligne.quantite, ligne.uniteDeBase),
                    style: JetonsTypographie.titre3.copyWith(color: jetons.texte),
                  ),
                ),
                IconButton.outlined(
                  tooltip: "Augmenter la quantité",
                  onPressed: () => surChangement(Quantite(ligne.quantite.unites + pas.unites)),
                  icon: IconeGoMyStock(NomIcone.ajouter, couleur: jetons.texte),
                ),
                const Spacer(),
                Text(
                  ligne.total.formater(),
                  style: JetonsTypographie.titre3.copyWith(color: jetons.texte),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class SelecteurDeModeDePaiement extends StatelessWidget {
  const SelecteurDeModeDePaiement({super.key, required this.mode, required this.surChoix});

  final ModeDePaiement mode;
  final ValueChanged<ModeDePaiement> surChoix;

  static String libelle(ModeDePaiement mode) {
    switch (mode) {
      case ModeDePaiement.especes:
        return "Espèces";
      case ModeDePaiement.wave:
        return "Wave";
      case ModeDePaiement.orangeMoney:
        return "Orange Money";
      case ModeDePaiement.autre:
        return "Autre";
    }
  }

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: ESPACE_8,
      runSpacing: ESPACE_8,
      children: [
        for (final option in ModeDePaiement.values)
          ChoiceChip(
            label: Text(libelle(option)),
            selected: option == mode,
            onSelected: (_) => surChoix(option),
          ),
      ],
    );
  }
}
