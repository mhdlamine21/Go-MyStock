import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/article_de_caisse.dart";

abstract interface class DepotDeCatalogue {
  // recherche par morceau de nom ou de libelle, les articles archives sont exclus
  Future<List<ArticleDeCaisse>> rechercher({
    required String boutiqueId,
    required String texte,
    int limite = 30,
  });

  Future<ArticleDeCaisse?> parCodeBarres({required String boutiqueId, required String codeBarres});
}
