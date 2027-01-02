import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/article_de_caisse.dart";

const String FILTRE_RECENTS = "Récents";
const String FILTRE_TOUS = "Tous";
const int LIMITE_RECENTS_CAISSE = 12;

// vue d'un produit dans la grille de vente : aucun cout n'est jamais expose ici
@immutable
final class ArticleDeGrille {
  const ArticleDeGrille({
    required this.article,
    required this.stockDisponible,
    this.categorie,
    this.derniereVente,
  });

  final ArticleDeCaisse article;
  final String? categorie;
  final int stockDisponible;
  final DateTime? derniereVente;

  bool get estEpuise => stockDisponible <= 0;
}

// Logique de tri de la grille de vente.
// Si la boutique n'a encore aucune vente, "Recents" affiche les premiers produits
// par ordre alphabetique pour ne jamais laisser la caisse vide.
abstract final class GrilleDeCaisse {
  static List<String> extraireCategories(List<ArticleDeGrille> articles) {
    final uniques = <String, String>{};
    for (final item in articles) {
      final nom = (item.categorie ?? "").trim();
      if (nom.isNotEmpty) {
        uniques.putIfAbsent(nom.toLowerCase(), () => nom);
      }
    }
    final liste = uniques.values.toList();
    liste.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return liste;
  }

  static List<ArticleDeGrille> filtrer({
    required List<ArticleDeGrille> articles,
    required String filtre,
    String recherche = "",
  }) {
    final saisie = recherche.trim().toLowerCase();
    var candidats = articles;
    if (saisie.isNotEmpty) {
      candidats = [
        for (final item in articles)
          if (item.article.libelle.toLowerCase().contains(saisie) ||
              (item.article.codeBarres ?? "").toLowerCase().contains(saisie))
            item,
      ];
      return _trierParNom(candidats);
    }

    if (filtre == FILTRE_RECENTS) {
      final vendus = [
        for (final item in candidats)
          if (item.derniereVente != null) item,
      ];
      if (vendus.isNotEmpty) {
        vendus.sort((a, b) {
          final cmpDate = b.derniereVente!.compareTo(a.derniereVente!);
          if (cmpDate != 0) {
            return cmpDate;
          }
          return a.article.libelle.toLowerCase().compareTo(b.article.libelle.toLowerCase());
        });
        return vendus.take(LIMITE_RECENTS_CAISSE).toList();
      }
      return _trierParNom(candidats).take(LIMITE_RECENTS_CAISSE).toList();
    }

    if (filtre == FILTRE_TOUS) {
      return _trierParNom(candidats);
    }

    final cible = filtre.trim().toLowerCase();
    final deCategorie = [
      for (final item in candidats)
        if ((item.categorie ?? "").trim().toLowerCase() == cible) item,
    ];
    return _trierParNom(deCategorie);
  }

  static List<ArticleDeGrille> _trierParNom(List<ArticleDeGrille> items) {
    final copie = List<ArticleDeGrille>.from(items);
    copie.sort((a, b) => a.article.libelle.toLowerCase().compareTo(b.article.libelle.toLowerCase()));
    return copie;
  }
}
