import "package:meta/meta.dart";

import "package:go_mystock/noyau/types/montant.dart";

@immutable
sealed class Remise {
  const Remise();
}

final class RemiseEnPourcentage extends Remise {
  const RemiseEnPourcentage(this.pourcentage);

  final int pourcentage;
}

final class RemiseEnMontant extends Remise {
  const RemiseEnMontant(this.montant);

  final Montant montant;
}
