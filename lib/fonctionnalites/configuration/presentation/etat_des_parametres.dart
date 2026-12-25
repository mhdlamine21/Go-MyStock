import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/configuration/domaine/entites/parametres_de_boutique.dart";

@immutable
final class EtatDesParametres {
  const EtatDesParametres({
    this.parametres,
    this.estEnChargement = true,
    this.messageDErreur,
    this.messageDeSucces,
  });

  final ParametresDeBoutique? parametres;
  final bool estEnChargement;
  final String? messageDErreur;
  final String? messageDeSucces;

  EtatDesParametres copier({
    ParametresDeBoutique? parametres,
    bool? estEnChargement,
    String? messageDErreur,
    String? messageDeSucces,
    bool effacerMessages = false,
  }) {
    var erreur = messageDErreur ?? this.messageDErreur;
    var succes = messageDeSucces ?? this.messageDeSucces;
    if (effacerMessages) {
      erreur = messageDErreur;
      succes = messageDeSucces;
    }
    return EtatDesParametres(
      parametres: parametres ?? this.parametres,
      estEnChargement: estEnChargement ?? this.estEnChargement,
      messageDErreur: erreur,
      messageDeSucces: succes,
    );
  }
}
