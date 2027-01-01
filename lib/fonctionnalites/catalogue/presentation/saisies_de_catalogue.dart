import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

// lecture tolerante de ce que tape un commercant : espaces, virgule, suffixe « F »
// chaque fonction rend null quand la saisie est inutilisable, l'ecran affiche alors une aide
abstract final class SaisiesDeCatalogue {
  static Montant? montant(String texte) {
    final chiffres = texte.replaceAll(RegExp(r"[\s  ]"), "").replaceAll(RegExp(r"[Ff]$"), "");
    if (!RegExp(r"^\d{1,9}$").hasMatch(chiffres)) {
      return null;
    }
    return Montant(int.parse(chiffres));
  }

  // saisie en pieces, kilos, litres ou metres
  static Quantite? quantite(String texte, UniteDeBase unite) {
    final nettoye = texte.trim();
    if (RegExp(r"^0+$").hasMatch(nettoye)) {
      return const Quantite(0);
    }
    final unites = unite.uniteDePrix.enBase(nettoye);
    if (unites == null) {
      return null;
    }
    return Quantite(unites);
  }

  // l'inverse de quantite : ce qu'on remet dans le champ
  static String texteDeQuantite(int unites, UniteDeBase unite) {
    if (unite == UniteDeBase.piece) {
      return "$unites";
    }
    var texte = (unites / unite.diviseurDePrix).toStringAsFixed(3);
    while (texte.endsWith("0")) {
      texte = texte.substring(0, texte.length - 1);
    }
    if (texte.endsWith(".")) {
      texte = texte.substring(0, texte.length - 1);
    }
    return texte.replaceAll(".", ",");
  }

  // JJ/MM/AAAA, ou rien du tout quand le produit n'a pas de date de peremption
  static DateCalendaire? dateFrancaise(String texte) {
    final correspondance = RegExp(r"^(\d{1,2})/(\d{1,2})/(\d{4})$").firstMatch(texte.trim());
    if (correspondance == null) {
      return null;
    }
    final jour = correspondance.group(1)!.padLeft(2, "0");
    final mois = correspondance.group(2)!.padLeft(2, "0");
    return DateCalendaire.analyser("${correspondance.group(3)}-$mois-$jour").valeurOuNull;
  }
}
