import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/cloture/domaine/entites/apercu_de_cloture.dart";
import "package:go_mystock/fonctionnalites/cloture/domaine/entites/cloture_de_caisse.dart";

@immutable
final class EtatDeCloture {
  const EtatDeCloture({
    this.apercu,
    this.derniereCloture,
    this.estEnChargement = true,
    this.messageDErreur,
    this.messageDeSucces,
  });

  final ApercuDeCloture? apercu;

  // la cloture la plus recente du jour, null si la caisse n'a pas encore ete cloturee
  final ClotureDeCaisse? derniereCloture;
  final bool estEnChargement;
  final String? messageDErreur;
  final String? messageDeSucces;

  EtatDeCloture copier({
    ApercuDeCloture? apercu,
    ClotureDeCaisse? derniereCloture,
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
    return EtatDeCloture(
      apercu: apercu ?? this.apercu,
      derniereCloture: derniereCloture ?? this.derniereCloture,
      estEnChargement: estEnChargement ?? this.estEnChargement,
      messageDErreur: erreur,
      messageDeSucces: succes,
    );
  }
}
