import "package:flutter/material.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/article_de_caisse.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/article_de_grille.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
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

// deux gros boutons en haut de la caisse : Normal (defaut) et Lebalma
class SelecteurModeVente extends StatelessWidget {
  const SelecteurModeVente({
    super.key,
    required this.modeLebalma,
    required this.surChoix,
  });

  final bool modeLebalma;
  final ValueChanged<bool> surChoix;

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    return Row(
      children: [
        Expanded(
          child: _bouton(
            jetons: jetons,
            icone: Icons.point_of_sale_outlined,
            libelle: "Normal",
            actif: !modeLebalma,
            auClic: () => surChoix(false),
          ),
        ),
        const SizedBox(width: ESPACE_8),
        Expanded(
          child: _bouton(
            jetons: jetons,
            icone: Icons.menu_book_outlined,
            libelle: "Lebalma",
            actif: modeLebalma,
            auClic: () => surChoix(true),
          ),
        ),
      ],
    );
  }

  Widget _bouton({
    required JetonsCouleurs jetons,
    required IconData icone,
    required String libelle,
    required bool actif,
    required VoidCallback auClic,
  }) {
    Color fond = jetons.surface;
    Color texte = jetons.texte;
    Color bordure = jetons.bordure;
    if (actif) {
      fond = jetons.primaire;
      texte = jetons.surPrimaire;
      bordure = jetons.primaire;
    }
    return Material(
      color: fond,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(RAYON_CARTE),
        side: BorderSide(color: bordure, width: 1.5),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(RAYON_CARTE),
        onTap: auClic,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: ESPACE_12, horizontal: ESPACE_8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icone, color: texte, size: 22),
              const SizedBox(width: ESPACE_8),
              Text(
                libelle,
                style: JetonsTypographie.titre3.copyWith(color: texte),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// tuile de la grille produit : icone (vignette photo en lot 20), nom, prix/unite, reste ou epuise
// aucun cout n'est jamais affiche
class TuileGrilleCaisse extends StatelessWidget {
  const TuileGrilleCaisse({
    super.key,
    required this.item,
    required this.auClic,
  });

  final ArticleDeGrille item;
  final VoidCallback auClic;

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    final article = item.article;
    final epuise = item.estEpuise;
    String texteStock;
    Color couleurStock = jetons.succes;
    Color couleurIcone = jetons.primaireTexte;
    if (epuise) {
      texteStock = "Épuisé";
      couleurStock = jetons.erreur;
      couleurIcone = jetons.texteDoux;
    } else {
      final reste = FormatageDeStock.quantite(Quantite(item.stockDisponible), article.unite);
      texteStock = "Reste $reste";
    }
    String textePrix = article.prixDeVente.formater();
    if (article.unite != UniteDeBase.piece) {
      textePrix = "$textePrix / ${article.unite.uniteDePrix.symbole}";
    }

    return Material(
      color: jetons.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(RAYON_CARTE),
        side: BorderSide(color: jetons.bordure),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(RAYON_CARTE),
        onTap: auClic,
        child: Padding(
          padding: const EdgeInsets.all(ESPACE_12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: jetons.fond,
                      borderRadius: BorderRadius.circular(RAYON_CHAMP),
                    ),
                    child: Icon(
                      Icons.inventory_2_outlined,
                      color: couleurIcone,
                      size: 22,
                    ),
                  ),
                  const Spacer(),
                  Flexible(
                    child: Text(
                      texteStock,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: JetonsTypographie.corpsPetit.copyWith(
                        color: couleurStock,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                article.libelle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: JetonsTypographie.titre3.copyWith(color: jetons.texte),
              ),
              const SizedBox(height: ESPACE_4),
              Text(
                textePrix,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: JetonsTypographie.corps.copyWith(
                  color: jetons.primaireTexte,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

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
