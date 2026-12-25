import "package:meta/meta.dart";

import "package:go_mystock/noyau/constantes.dart";

// montant en francs cfa entiers, jamais de decimales
@immutable
final class Montant implements Comparable<Montant> {
  const Montant(this.francs);

  static const Montant zero = Montant(0);

  final int francs;

  bool get estZero => francs == 0;

  bool get estPositif => francs > 0;

  bool get estNegatif => francs < 0;

  Montant operator +(Montant autre) => Montant(francs + autre.francs);

  Montant operator -(Montant autre) => Montant(francs - autre.francs);

  Montant operator -() => Montant(-francs);

  bool operator <(Montant autre) => francs < autre.francs;

  bool operator <=(Montant autre) => francs <= autre.francs;

  bool operator >(Montant autre) => francs > autre.francs;

  bool operator >=(Montant autre) => francs >= autre.francs;

  // prix unitaire multiplie par une quantite, arrondi au franc le plus proche
  // la moitie est arrondie en s'eloignant de zero
  // diviseur 1000 pour un prix au kilo et une quantite en grammes
  Montant fois(int quantite, {int diviseur = 1}) {
    if (diviseur <= 0) {
      throw ArgumentError.value(diviseur, "diviseur", "doit etre strictement positif");
    }
    final produit = francs * quantite;
    var signe = 1;
    if (produit < 0) {
      signe = -1;
    }
    final valeurAbsolue = produit.abs();
    final arrondi = (valeurAbsolue * 2 + diviseur) ~/ (diviseur * 2);
    return Montant(signe * arrondi);
  }

  // montant de la remise, arrondi au franc inferieur
  Montant remiseEnPourcentage(int pourcentage) {
    if (pourcentage < 0 || pourcentage > POURCENTAGE_MAXIMUM) {
      throw ArgumentError.value(pourcentage, "pourcentage", "doit etre entre 0 et 100");
    }
    return Montant((francs * pourcentage) ~/ POURCENTAGE_MAXIMUM);
  }

  Montant apresRemiseEnPourcentage(int pourcentage) {
    return this - remiseEnPourcentage(pourcentage);
  }

  // exemple : 12 500 F avec espaces insecables
  String formater() {
    final chiffres = francs.abs().toString();
    final tampon = StringBuffer();
    if (estNegatif) {
      tampon.write("-");
    }
    for (var index = 0; index < chiffres.length; index++) {
      final chiffresRestants = chiffres.length - index;
      final estDebutDeGroupe = index > 0 && chiffresRestants % 3 == 0;
      if (estDebutDeGroupe) {
        tampon.write(ESPACE_INSECABLE);
      }
      tampon.write(chiffres[index]);
    }
    tampon.write("$ESPACE_INSECABLE$DEVISE_SYMBOLE");
    return tampon.toString();
  }

  @override
  int compareTo(Montant autre) => francs.compareTo(autre.francs);

  @override
  bool operator ==(Object autre) => autre is Montant && autre.francs == francs;

  @override
  int get hashCode => francs.hashCode;

  @override
  String toString() => formater();
}
