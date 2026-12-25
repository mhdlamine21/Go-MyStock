import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/authentification/domaine/entites/erreurs_d_authentification.dart";
import "package:go_mystock/noyau/constantes.dart";
import "package:go_mystock/noyau/types/resultat.dart";

// code a 4 a 6 chiffres, jamais affiche ni journalise
@immutable
final class Pin {
  const Pin._(this.chiffres);

  final String chiffres;

  static Resultat<Pin> creer(String texte) {
    final longueurValide =
        texte.length >= LONGUEUR_PIN_MINIMUM && texte.length <= LONGUEUR_PIN_MAXIMUM;
    if (!longueurValide || !RegExp(r"^\d+$").hasMatch(texte)) {
      return const Echec<Pin>(
        PinInvalide("le code doit contenir entre 4 et 6 chiffres"),
      );
    }
    if (_estTropFaible(texte)) {
      return const Echec<Pin>(PinTropFaible("ce code est trop simple, evitez 0000 ou 1234"));
    }
    return Succes<Pin>(Pin._(texte));
  }

  // chiffres identiques ou suite montante ou descendante
  static bool _estTropFaible(String texte) {
    final chiffres = texte.codeUnits;
    var estIdentique = true;
    var estMontante = true;
    var estDescendante = true;
    for (var i = 1; i < chiffres.length; i++) {
      if (chiffres[i] != chiffres[0]) {
        estIdentique = false;
      }
      if (chiffres[i] != chiffres[i - 1] + 1) {
        estMontante = false;
      }
      if (chiffres[i] != chiffres[i - 1] - 1) {
        estDescendante = false;
      }
    }
    return estIdentique || estMontante || estDescendante;
  }

  @override
  String toString() => "Pin(***)";
}
