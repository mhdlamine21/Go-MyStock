import "package:go_mystock/noyau/types/montant.dart";

class EvaluationDePrix {
  const EvaluationDePrix({
    required this.estValide,
    required this.estNegocie,
    required this.exigeCodeGerant,
    required this.estAPerte,
    required this.ecart,
  });

  final bool estValide;
  final bool estNegocie;
  final bool exigeCodeGerant;

  // information reservee au gerant, elle revele le cout
  final bool estAPerte;

  // francs en dessous du prix souhaite
  final int ecart;
}

abstract final class PolitiqueDePrix {
  static EvaluationDePrix evaluer({
    required Montant prixSaisi,
    required Montant prixSouhaite,
    Montant? prixMinimum,
    Montant? cout,
  }) {
    final prix = prixSaisi.francs;

    var ecart = 0;
    if (prix < prixSouhaite.francs) {
      ecart = prixSouhaite.francs - prix;
    }

    var exigeCodeGerant = false;
    if (prixMinimum != null && prix < prixMinimum.francs) {
      exigeCodeGerant = true;
    }

    var estAPerte = false;
    if (cout != null && prix < cout.francs) {
      estAPerte = true;
    }

    return EvaluationDePrix(
      estValide: prix > 0,
      estNegocie: ecart > 0,
      exigeCodeGerant: exigeCodeGerant,
      estAPerte: estAPerte,
      ecart: ecart,
    );
  }
}
