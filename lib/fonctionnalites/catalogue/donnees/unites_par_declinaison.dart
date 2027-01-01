import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";

Future<Map<String, UniteDeBase>> unitesParDeclinaison(BaseLocale base) async {
  final produits = await base.select(base.produits).get();
  final parProduit = <String, UniteDeBase>{
    for (final produit in produits) produit.id: produit.uniteDeBase,
  };
  final declinaisons = await base.select(base.declinaisons).get();
  return {
    for (final declinaison in declinaisons)
      if (parProduit[declinaison.produitId] != null)
        declinaison.id: parProduit[declinaison.produitId]!,
  };
}
