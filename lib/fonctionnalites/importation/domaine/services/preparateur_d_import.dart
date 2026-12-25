import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/services/validation_de_produit.dart";
import "package:go_mystock/fonctionnalites/importation/domaine/entites/erreurs_d_import.dart";
import "package:go_mystock/fonctionnalites/importation/domaine/entites/produit_a_importer.dart";
import "package:go_mystock/fonctionnalites/importation/domaine/services/lecteur_de_csv.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/resultat.dart";

// transforme un fichier en produits verifies, ligne par ligne
// une ligne fausse n'arrete pas les autres
abstract final class PreparateurDImport {
  static const int NOMBRE_DE_LIGNES_MAXIMUM = 500;

  static const Map<String, String> _COLONNES = {
    "nom": "nom",
    "produit": "nom",
    "designation": "nom",
    "libelle": "nom",
    "prix": "prix",
    "prixdevente": "prix",
    "prixvente": "prix",
    "prixttc": "prix",
    "unite": "unite",
    "categorie": "categorie",
    "rayon": "categorie",
    "famille": "categorie",
    "codebarres": "codebarres",
    "codebarre": "codebarres",
    "code": "codebarres",
    "ean": "codebarres",
    "seuil": "seuil",
    "seuildalerte": "seuil",
    "stockminimum": "seuil",
  };

  static Resultat<ApercuDImport> preparer(String texte) {
    final lignes = LecteurDeCsv.lire(texte);
    if (lignes.length < 2) {
      return const Echec<ApercuDImport>(
        FichierDImportInvalide("fichier_vide", "le fichier ne contient aucun produit"),
      );
    }
    if (lignes.length - 1 > NOMBRE_DE_LIGNES_MAXIMUM) {
      return const Echec<ApercuDImport>(
        FichierDImportInvalide("fichier_trop_long", "le fichier depasse 500 produits"),
      );
    }
    final colonnes = _repererLesColonnes(lignes.first);
    if (!colonnes.containsKey("nom") || !colonnes.containsKey("prix")) {
      return const Echec<ApercuDImport>(
        FichierDImportInvalide("colonnes_manquantes", "les colonnes nom et prix sont obligatoires"),
      );
    }

    final produits = <ProduitAImporter>[];
    final erreurs = <ErreurDeLigneImport>[];
    final codesVus = <String>{};
    for (var indice = 1; indice < lignes.length; indice++) {
      final numero = indice + 1;
      final cellules = lignes[indice];
      String lire(String colonne) {
        final position = colonnes[colonne];
        if (position == null || position >= cellules.length) {
          return "";
        }
        return cellules[position].trim();
      }

      final nom = lire("nom");
      if (nom.isEmpty || nom.length > ValidationDeProduit.LONGUEUR_NOM_MAXIMUM) {
        erreurs.add(ErreurDeLigneImport(numeroDeLigne: numero, code: "nom_manquant"));
        continue;
      }
      final prix = lirePrix(lire("prix"));
      if (prix == null) {
        erreurs.add(ErreurDeLigneImport(numeroDeLigne: numero, code: "prix_invalide"));
        continue;
      }
      final unite = lireUnite(lire("unite"));
      if (unite == null) {
        erreurs.add(ErreurDeLigneImport(numeroDeLigne: numero, code: "unite_inconnue"));
        continue;
      }
      final texteDuSeuil = lire("seuil");
      int? seuil;
      if (texteDuSeuil.isNotEmpty) {
        seuil = lireSeuil(texteDuSeuil, unite);
        if (seuil == null) {
          erreurs.add(ErreurDeLigneImport(numeroDeLigne: numero, code: "seuil_invalide"));
          continue;
        }
      }
      final codeBarres = ValidationDeProduit.nettoyer(lire("codebarres"));
      if (codeBarres != null && !codesVus.add(codeBarres)) {
        erreurs.add(ErreurDeLigneImport(numeroDeLigne: numero, code: "code_barres_en_double"));
        continue;
      }
      produits.add(
        ProduitAImporter(
          numeroDeLigne: numero,
          nom: nom,
          unite: unite,
          prixDeVente: prix,
          categorie: ValidationDeProduit.nettoyer(lire("categorie")),
          codeBarres: codeBarres,
          seuilDAlerte: seuil,
        ),
      );
    }
    return Succes<ApercuDImport>(ApercuDImport(produits: produits, erreurs: erreurs));
  }

  // « Prix de vente », « PRIX_VENTE » et « prix-vente » designent la meme colonne
  static String normaliserUnEntete(String entete) {
    var texte = entete.trim().toLowerCase();
    const accents = {
      "é": "e", "è": "e", "ê": "e", "ë": "e",
      "à": "a", "â": "a", "î": "i", "ï": "i",
      "ô": "o", "ù": "u", "û": "u", "ç": "c",
    };
    accents.forEach((accent, lettre) => texte = texte.replaceAll(accent, lettre));
    return texte.replaceAll(RegExp(r"[^a-z0-9]"), "");
  }

  static Map<String, int> _repererLesColonnes(List<String> entetes) {
    final colonnes = <String, int>{};
    for (var position = 0; position < entetes.length; position++) {
      final nom = _COLONNES[normaliserUnEntete(entetes[position])];
      if (nom != null && !colonnes.containsKey(nom)) {
        colonnes[nom] = position;
      }
    }
    return colonnes;
  }

  // accepte 2500, 2 500, 2.500, 2500 F et 2500 FCFA, refuse zero et les decimales
  static Montant? lirePrix(String texte) {
    var nettoye = texte.replaceAll(RegExp(r"[\s\u00A0\u202F]"), "").toUpperCase();
    for (final suffixe in ["FCFA", "XOF", "F"]) {
      if (nettoye.endsWith(suffixe)) {
        nettoye = nettoye.substring(0, nettoye.length - suffixe.length);
        break;
      }
    }
    if (RegExp(r"^\d{1,3}([.,]\d{3})+$").hasMatch(nettoye)) {
      nettoye = nettoye.replaceAll(RegExp(r"[.,]"), "");
    }
    if (!RegExp(r"^\d{1,9}$").hasMatch(nettoye)) {
      return null;
    }
    final valeur = int.parse(nettoye);
    if (valeur <= 0) {
      return null;
    }
    return Montant(valeur);
  }

  // vide veut dire a la piece, comme dans le formulaire de creation
  static UniteDeBase? lireUnite(String texte) {
    final nettoye = normaliserUnEntete(texte);
    if (nettoye.isEmpty) {
      return UniteDeBase.piece;
    }
    const pieces = {"piece", "pieces", "pc", "pcs", "unite", "u"};
    const poids = {"kg", "kilo", "kilos", "gramme", "grammes", "g", "poids"};
    if (pieces.contains(nettoye)) {
      return UniteDeBase.piece;
    }
    if (poids.contains(nettoye)) {
      return UniteDeBase.gramme;
    }
    return null;
  }

  // comme au formulaire : en pieces, ou en kilos pour un produit au poids
  static int? lireSeuil(String texte, UniteDeBase unite) {
    final nettoye = texte.trim().replaceAll(",", ".");
    switch (unite) {
      case UniteDeBase.piece:
        if (!RegExp(r"^\d{1,7}$").hasMatch(nettoye)) {
          return null;
        }
        return int.parse(nettoye);
      case UniteDeBase.gramme:
        if (!RegExp(r"^\d{1,5}(\.\d{1,3})?$").hasMatch(nettoye)) {
          return null;
        }
        return (double.parse(nettoye) * 1000).round();
    }
  }
}
