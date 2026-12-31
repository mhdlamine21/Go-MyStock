import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/importation/domaine/entites/erreurs_d_import.dart";
import "package:go_mystock/fonctionnalites/importation/domaine/entites/produit_a_importer.dart";
import "package:go_mystock/fonctionnalites/importation/domaine/services/preparateur_d_import.dart";
import "package:go_mystock/noyau/types/montant.dart";

ApercuDImport apercu(String texte) {
  final apercu = PreparateurDImport.preparer(texte).valeurOuNull;
  expect(apercu, isNotNull);
  return apercu!;
}

void main() {
  group("PreparateurDImport.preparer", () {
    test("lit les colonnes quel que soit l'ordre, les accents et la casse", () {
      final resultat = apercu(
        "Catégorie;Prix de vente;Désignation;Code-barres;Seuil d'alerte\n"
        "Laitier;3 500 F;Lait en poudre;611001;5\n",
      );
      expect(resultat.erreurs, isEmpty);
      final produit = resultat.produits.single;
      expect(produit.nom, "Lait en poudre");
      expect(produit.prixDeVente, const Montant(3500));
      expect(produit.categorie, "Laitier");
      expect(produit.codeBarres, "611001");
      expect(produit.seuilDAlerte, 5);
      expect(produit.unite, UniteDeBase.piece);
      expect(produit.numeroDeLigne, 2);
    });

    test("un produit au poids a son seuil en kilos converti en grammes", () {
      final resultat = apercu("nom;prix;unite;seuil\nRiz;650;kg;2,5\n");
      final produit = resultat.produits.single;
      expect(produit.unite, UniteDeBase.gramme);
      expect(produit.seuilDAlerte, 2500);
    });

    test("une ligne fausse n'arrete pas les autres et garde son numero", () {
      final resultat = apercu(
        "nom;prix;unite;seuil\n"
        "Lait;3500;;\n"
        ";500;;\n"
        "Sucre;abc;;\n"
        "Huile;1500;carton;\n"
        "Savon;300;;-1\n"
        "Thé;250;;\n",
      );
      expect(resultat.produits.map((p) => p.nom), ["Lait", "Thé"]);
      expect(
        resultat.erreurs.map((e) => "${e.numeroDeLigne}:${e.code}"),
        ["3:nom_manquant", "4:prix_invalide", "5:unite_inconnue", "6:seuil_invalide"],
      );
    });

    test("refuse un code-barres repete dans le fichier", () {
      final resultat = apercu("nom;prix;code\nA;100;123\nB;200;123\n");
      expect(resultat.produits.length, 1);
      expect(resultat.erreurs.single.code, "code_barres_en_double");
      expect(resultat.erreurs.single.numeroDeLigne, 3);
    });

    test("refuse un fichier sans colonne prix", () {
      final resultat = PreparateurDImport.preparer("nom;categorie\nLait;Laitier\n");
      final erreur = resultat.erreurOuNull;
      expect(erreur, isA<FichierDImportInvalide>());
      expect(erreur!.code, "colonnes_manquantes");
    });

    test("refuse un fichier avec seulement l'en-tete", () {
      expect(PreparateurDImport.preparer("nom;prix\n").erreurOuNull!.code, "fichier_vide");
    });

    test("refuse un fichier de plus de 500 produits", () {
      final tampon = StringBuffer("nom;prix\n");
      for (var indice = 0; indice < 501; indice++) {
        tampon.writeln("P$indice;100");
      }
      final erreur = PreparateurDImport.preparer(tampon.toString()).erreurOuNull;
      expect(erreur!.code, "fichier_trop_long");
    });
  });

  group("PreparateurDImport.lirePrix", () {
    test("accepte les ecritures courantes", () {
      expect(PreparateurDImport.lirePrix("2500"), const Montant(2500));
      expect(PreparateurDImport.lirePrix("2 500"), const Montant(2500));
      expect(PreparateurDImport.lirePrix("2.500"), const Montant(2500));
      expect(PreparateurDImport.lirePrix("2500 FCFA"), const Montant(2500));
      expect(PreparateurDImport.lirePrix("2500f"), const Montant(2500));
    });

    test("refuse zero, les decimales et le texte", () {
      expect(PreparateurDImport.lirePrix("0"), isNull);
      expect(PreparateurDImport.lirePrix("12,5"), isNull);
      expect(PreparateurDImport.lirePrix("-300"), isNull);
      expect(PreparateurDImport.lirePrix(""), isNull);
      expect(PreparateurDImport.lirePrix("abc"), isNull);
    });
  });
}
