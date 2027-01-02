import "package:drift/drift.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/depots/depot_de_catalogue.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/article_de_caisse.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/reglage_de_vente.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/types/montant.dart";

class DepotDeCatalogueLocal implements DepotDeCatalogue {
  DepotDeCatalogueLocal(this._base);

  final BaseLocale _base;

  @override
  Future<List<ArticleDeCaisse>> rechercher({
    required String boutiqueId,
    required String texte,
    int limite = 30,
  }) async {
    final saisie = _nettoyer(texte);
    if (saisie.isEmpty) {
      return const [];
    }
    final motif = "%$saisie%";
    final requete = _requeteDeBase(boutiqueId)
      ..where(
        _base.produits.nom.like(motif) |
            _base.declinaisons.libelle.like(motif) |
            _base.declinaisons.codeBarres.like(motif),
      )
      ..orderBy([
        OrderingTerm.asc(_base.produits.nom),
        OrderingTerm.asc(_base.declinaisons.libelle),
      ])
      ..limit(limite);
    final lignes = await requete.get();
    return lignes.map(_versArticle).toList();
  }

  @override
  Future<ArticleDeCaisse?> parCodeBarres({
    required String boutiqueId,
    required String codeBarres,
  }) async {
    final requete = _requeteDeBase(boutiqueId)
      ..where(_base.declinaisons.codeBarres.equals(codeBarres.trim()))
      ..limit(1);
    final lignes = await requete.get();
    if (lignes.isEmpty) {
      return null;
    }
    return _versArticle(lignes.first);
  }

  JoinedSelectStatement<HasResultSet, dynamic> _requeteDeBase(String boutiqueId) {
    return _base.select(_base.declinaisons).join([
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
  }

  ArticleDeCaisse _versArticle(TypedResult ligne) {
    final produit = ligne.readTable(_base.produits);
    final declinaison = ligne.readTable(_base.declinaisons);
    var libelle = produit.nom;
    if (!declinaison.estParDefaut) {
      libelle = "${produit.nom} ${declinaison.libelle}";
    }
    final ligneReglage = ligne.readTableOrNull(_base.reglagesDeVente);
    ReglageDeVente? reglage;
    if (ligneReglage != null) {
      reglage = ReglageDeVente.depuisTexte(
        ligneReglage.unites,
        ligneReglage.unitePrix,
        aDateExpiration: ligneReglage.aDateExpiration,
      );
    }
    return ArticleDeCaisse(
      declinaisonId: declinaison.id,
      libelle: libelle,
      prixDeVente: Montant(declinaison.prixDeVente),
      prixMinimum: _montantOuNul(declinaison.prixMinimum),
      unite: produit.uniteDeBase,
      codeBarres: declinaison.codeBarres,
      reglage: reglage,
      cheminPhoto: produit.cheminPhoto,
    );
  }

  // les caracteres % et _ de la saisie ne doivent pas servir de jokers : on les retire
  String _nettoyer(String texte) {
    return texte.replaceAll("%", "").replaceAll("_", "").trim();
  }
}

Montant? _montantOuNul(int? francs) {
  if (francs == null) {
    return null;
  }
  return Montant(francs);
}
