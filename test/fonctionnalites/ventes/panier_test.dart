import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/article_de_caisse.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/mode_de_paiement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/panier.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/remise.dart";
import "package:go_mystock/fonctionnalites/ventes/presentation/formatage_de_caisse.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

const lait = ArticleDeCaisse(
  declinaisonId: "lait",
  libelle: "Lait 400 g",
  prixDeVente: Montant(3500),
  unite: UniteDeBase.piece,
);

const riz = ArticleDeCaisse(
  declinaisonId: "riz",
  libelle: "Riz brisé",
  prixDeVente: Montant(600),
  unite: UniteDeBase.gramme,
);

void main() {
  group("Panier", () {
    test("un panier neuf est vide, en especes, sans remise", () {
      const panier = Panier();
      expect(panier.estVide, isTrue);
      expect(panier.modeDePaiement, ModeDePaiement.especes);
      expect(panier.totaux.valeurOuNull?.total, Montant.zero);
    });

    test("ajouter deux fois le meme article augmente la quantite", () {
      final panier = const Panier().avecArticle(lait).avecArticle(lait);
      expect(panier.lignes, hasLength(1));
      expect(panier.lignes.first.quantite, const Quantite(2));
      expect(panier.totaux.valeurOuNull?.total, const Montant(7000));
    });

    test("un produit au poids entre a un kilo et avance par pas de 100 g", () {
      final panier = const Panier().avecArticle(riz).avecArticle(riz);
      expect(panier.lignes.first.quantite, const Quantite(1100));
      expect(panier.totaux.valeurOuNull?.total, const Montant(660));
    });

    test("une quantite nulle retire la ligne", () {
      final panier = const Panier().avecArticle(lait).avecQuantite("lait", Quantite.zero);
      expect(panier.estVide, isTrue);
    });

    test("sans retire seulement la ligne visee", () {
      final panier = const Panier().avecArticle(lait).avecArticle(riz).sans("lait");
      expect(panier.lignes.map((ligne) => ligne.declinaisonId), ["riz"]);
    });

    test("la remise et le mode de paiement survivent aux modifications", () {
      final panier = const Panier()
          .avecRemise(const RemiseEnPourcentage(10))
          .avecModeDePaiement(ModeDePaiement.wave)
          .avecArticle(lait);
      expect(panier.modeDePaiement, ModeDePaiement.wave);
      expect(panier.totaux.valeurOuNull?.total, const Montant(3150));
    });

    test("le panier d'origine n'est jamais modifie", () {
      const origine = Panier();
      origine.avecArticle(lait);
      expect(origine.estVide, isTrue);
    });
  });

  group("FormatageDeCaisse", () {
    test("affiche les pieces, les grammes et les kilos", () {
      final pieces = const Panier().avecArticle(lait).lignes.first;
      expect(FormatageDeCaisse.quantite(pieces), "1");
      final kilo = const Panier().avecArticle(riz).lignes.first;
      expect(FormatageDeCaisse.quantite(kilo), "1 kg");
      final demi = const Panier().avecArticle(riz).avecQuantite("riz", const Quantite(1500));
      expect(FormatageDeCaisse.quantite(demi.lignes.first), "1,5 kg");
      final peu = const Panier().avecArticle(riz).avecQuantite("riz", const Quantite(250));
      expect(FormatageDeCaisse.quantite(peu.lignes.first), "250 g");
    });
  });
}
