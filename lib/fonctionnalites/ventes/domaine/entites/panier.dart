import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/article_de_caisse.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/ligne_de_panier.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/mode_de_paiement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/remise.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/services/calculateur_de_vente.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";
import "package:go_mystock/noyau/types/resultat.dart";

// panier en cours de saisie : immuable, chaque modification rend un nouveau panier
@immutable
final class Panier {
  const Panier({
    this.lignes = const [],
    this.remise,
    this.modeDePaiement = ModeDePaiement.especes,
  });

  final List<LigneDePanier> lignes;
  final Remise? remise;
  final ModeDePaiement modeDePaiement;

  bool get estVide => lignes.isEmpty;

  Resultat<TotauxDeVente> get totaux {
    return CalculateurDeVente.calculer(lignes: lignes, remise: remise);
  }

  Panier avecArticle(ArticleDeCaisse article, {Montant? prix}) {
    final indice = lignes.indexWhere((ligne) => ligne.declinaisonId == article.declinaisonId);
    if (indice < 0) {
      final nouvelleLigne = LigneDePanier(
        declinaisonId: article.declinaisonId,
        libelle: article.libelle,
        quantite: article.quantiteInitiale,
        prixUnitaire: prix ?? article.prixDeVente,
        diviseurDePrix: article.unite.diviseurDePrix,
        prixSouhaite: article.prixDeVente,
        prixMinimum: article.prixMinimum,
        unite: article.unite,
        reglage: article.reglage,
      );
      return _avecLignes([...lignes, nouvelleLigne]);
    }
    final existante = lignes[indice];
    final quantite = Quantite(existante.quantite.unites + article.pasDeQuantite.unites);
    return avecQuantite(article.declinaisonId, quantite);
  }

  // une quantite nulle ou negative retire la ligne
  Panier avecQuantite(String declinaisonId, Quantite quantite) {
    if (!quantite.estPositive) {
      return sans(declinaisonId);
    }
    final nouvelles = <LigneDePanier>[];
    for (final ligne in lignes) {
      if (ligne.declinaisonId == declinaisonId) {
        nouvelles.add(ligne.copier(quantite: quantite));
      } else {
        nouvelles.add(ligne);
      }
    }
    return _avecLignes(nouvelles);
  }

  Panier avecPrix(String declinaisonId, Montant prix) {
    final nouvelles = <LigneDePanier>[];
    for (final ligne in lignes) {
      if (ligne.declinaisonId == declinaisonId) {
        nouvelles.add(ligne.copier(prixUnitaire: prix, prixModifieManuellement: true));
      } else {
        nouvelles.add(ligne);
      }
    }
    return _avecLignes(nouvelles);
  }

  Panier avecTotal(String declinaisonId, Quantite quantite, Montant total) {
    final nouvelles = <LigneDePanier>[];
    for (final ligne in lignes) {
      if (ligne.declinaisonId == declinaisonId) {
        nouvelles.add(
          ligne.copier(
            quantite: quantite,
            // prix a l'unite deduit, pour le minimum et les rapports
            prixUnitaire: total.fois(ligne.diviseurDePrix, diviseur: quantite.unites),
            totalConvenu: total,
            prixModifieManuellement: true,
          ),
        );
      } else {
        nouvelles.add(ligne);
      }
    }
    return _avecLignes(nouvelles);
  }

  Panier sans(String declinaisonId) {
    final restantes = lignes.where((ligne) => ligne.declinaisonId != declinaisonId).toList();
    return _avecLignes(restantes);
  }

  Panier avecRemise(Remise? nouvelleRemise) {
    return Panier(lignes: lignes, remise: nouvelleRemise, modeDePaiement: modeDePaiement);
  }

  Panier avecModeDePaiement(ModeDePaiement mode) {
    return Panier(lignes: lignes, remise: remise, modeDePaiement: mode);
  }

  Panier _avecLignes(List<LigneDePanier> nouvelles) {
    return Panier(lignes: nouvelles, remise: remise, modeDePaiement: modeDePaiement);
  }
}
