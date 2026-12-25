import "package:meta/meta.dart";

// quantite entiere en unite de base : pieces, ou grammes pour les produits au poids
@immutable
final class Quantite implements Comparable<Quantite> {
  const Quantite(this.unites);

  static const Quantite zero = Quantite(0);

  final int unites;

  bool get estZero => unites == 0;

  bool get estPositive => unites > 0;

  bool get estNegative => unites < 0;

  static Quantite minimum(Quantite premiere, Quantite seconde) {
    if (premiere <= seconde) {
      return premiere;
    }
    return seconde;
  }

  Quantite operator +(Quantite autre) => Quantite(unites + autre.unites);

  Quantite operator -(Quantite autre) => Quantite(unites - autre.unites);

  Quantite operator -() => Quantite(-unites);

  bool operator <(Quantite autre) => unites < autre.unites;

  bool operator <=(Quantite autre) => unites <= autre.unites;

  bool operator >(Quantite autre) => unites > autre.unites;

  bool operator >=(Quantite autre) => unites >= autre.unites;

  @override
  int compareTo(Quantite autre) => unites.compareTo(autre.unites);

  @override
  bool operator ==(Object autre) => autre is Quantite && autre.unites == unites;

  @override
  int get hashCode => unites.hashCode;

  @override
  String toString() => "$unites";
}
