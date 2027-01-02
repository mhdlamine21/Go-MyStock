import "package:drift/drift.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/article_de_caisse.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/article_de_grille.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/reglage_de_vente.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/lot.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";
import "package:go_mystock/noyau/types/montant.dart";

// Prepare les tuiles affichees a la caisse.
// Le stock affiche ne compte que les lots positifs non expires, et les prix d'achat
// ne sont jamais lus ici pour qu'un vendeur ne puisse pas y acceder.
class LecteurGrilleCaisse {
  LecteurGrilleCaisse(this._base);

  final BaseLocale _base;

  Future<List<ArticleDeGrille>> charger({
    required String boutiqueId,
    required DateCalendaire aujourdhui,
  }) async {
    final requete = _base.select(_base.declinaisons).join([
      innerJoin(_base.produits, _base.produits.id.equalsExp(_base.declinaisons.produitId)),
      leftOuterJoin(
        _base.reglagesDeVente,
        _base.reglagesDeVente.declinaisonId.equalsExp(_base.declinaisons.id),
      ),
    ])..where(
      _base.produits.boutiqueId.equals(boutiqueId) &
          _base.produits.estArchive.equals(false) &
          _base.declinaisons.estArchive.equals(false),
    );
    final lignesCatalogue = await requete.get();
    if (lignesCatalogue.isEmpty) {
      return const [];
    }

    final stockParDeclinaison = await _stocksDisponibles(boutiqueId, aujourdhui);
    final dernieresVentes = await _dernieresVentes(boutiqueId);

    final articles = <ArticleDeGrille>[];
    for (final ligne in lignesCatalogue) {
      final produit = ligne.readTable(_base.produits);
      final declinaison = ligne.readTable(_base.declinaisons);
      final ligneReglage = ligne.readTableOrNull(_base.reglagesDeVente);
      var libelle = produit.nom;
      if (!declinaison.estParDefaut) {
        libelle = "${produit.nom} ${declinaison.libelle}";
      }
      ReglageDeVente? reglage;
      if (ligneReglage != null) {
        reglage = ReglageDeVente.depuisTexte(
          ligneReglage.unites,
          ligneReglage.unitePrix,
          aDateExpiration: ligneReglage.aDateExpiration,
        );
      }
      Montant? minimum;
      if (declinaison.prixMinimum != null) {
        minimum = Montant(declinaison.prixMinimum!);
      }
      final article = ArticleDeCaisse(
        declinaisonId: declinaison.id,
        libelle: libelle,
        prixDeVente: Montant(declinaison.prixDeVente),
        prixMinimum: minimum,
        unite: produit.uniteDeBase,
        codeBarres: declinaison.codeBarres,
        reglage: reglage,
        cheminPhoto: produit.cheminPhoto,
      );
      articles.add(
        ArticleDeGrille(
          article: article,
          categorie: produit.categorie,
          stockDisponible: stockParDeclinaison[declinaison.id] ?? 0,
          derniereVente: dernieresVentes[declinaison.id],
        ),
      );
    }
    return articles;
  }

  Future<Map<String, int>> _stocksDisponibles(
    String boutiqueId,
    DateCalendaire aujourdhui,
  ) async {
    final lots = await _base.select(_base.lots).get();
    final mouvements = await (_base.select(_base.mouvementsDeStock)
          ..where((table) => table.boutiqueId.equals(boutiqueId)))
        .get();
    final stockParLot = <String, int>{};
    final sansLotParDeclinaison = <String, int>{};
    for (final mouvement in mouvements) {
      final lotId = mouvement.lotId;
      if (lotId == null) {
        sansLotParDeclinaison[mouvement.declinaisonId] =
            (sansLotParDeclinaison[mouvement.declinaisonId] ?? 0) + mouvement.variation;
      } else {
        stockParLot[lotId] = (stockParLot[lotId] ?? 0) + mouvement.variation;
      }
    }
    final disponible = <String, int>{};
    for (final lot in lots) {
      final qte = stockParLot[lot.id] ?? 0;
      if (qte <= 0) {
        continue;
      }
      DateCalendaire? datePeremption;
      final brutPeremption = lot.datePeremption;
      if (brutPeremption != null) {
        datePeremption = DateCalendaire.analyser(brutPeremption).valeurOuNull;
      }
      final entite = Lot(
        id: lot.id,
        declinaisonId: lot.declinaisonId,
        numeroDeLot: lot.numeroDeLot,
        dateDeReception: lot.dateDeReception,
        datePeremption: datePeremption,
      );
      if (entite.estExpire(aujourdhui)) {
        continue;
      }
      disponible[lot.declinaisonId] = (disponible[lot.declinaisonId] ?? 0) + qte;
    }
    sansLotParDeclinaison.forEach((declinaisonId, qte) {
      if (qte > 0) {
        disponible[declinaisonId] = (disponible[declinaisonId] ?? 0) + qte;
      }
    });
    return disponible;
  }

  Future<Map<String, DateTime>> _dernieresVentes(String boutiqueId) async {
    final requete = _base.select(_base.lignesDeVente).join([
      innerJoin(_base.ventes, _base.ventes.id.equalsExp(_base.lignesDeVente.venteId)),
    ])..where(
      _base.ventes.boutiqueId.equals(boutiqueId) &
          _base.ventes.statut.equalsValue(StatutDeVente.validee),
    );
    final lignes = await requete.get();
    final resultat = <String, DateTime>{};
    for (final ligne in lignes) {
      final lv = ligne.readTable(_base.lignesDeVente);
      final vente = ligne.readTable(_base.ventes);
      final precedent = resultat[lv.declinaisonId];
      if (precedent == null || vente.creeLe.isAfter(precedent)) {
        resultat[lv.declinaisonId] = vente.creeLe;
      }
    }
    return resultat;
  }
}

final fournisseurLecteurGrilleCaisse = Provider<LecteurGrilleCaisse>((ref) {
  return LecteurGrilleCaisse(ref.watch(fournisseurBaseLocale));
});
