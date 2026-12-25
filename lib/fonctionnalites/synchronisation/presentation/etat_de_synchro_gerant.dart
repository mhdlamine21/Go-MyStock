import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/vue_de_la_file.dart";

@immutable
final class EtatDeLEcranDeSynchro {
  const EtatDeLEcranDeSynchro({
    this.vue = const VueDeLaFile(operations: []),
    this.estEnChargement = true,
    this.messageDErreur,
    this.messageDeSucces,
  });

  final VueDeLaFile vue;
  final bool estEnChargement;
  final String? messageDErreur;
  final String? messageDeSucces;

  EtatDeLEcranDeSynchro copier({
    VueDeLaFile? vue,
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
    return EtatDeLEcranDeSynchro(
      vue: vue ?? this.vue,
      estEnChargement: estEnChargement ?? this.estEnChargement,
      messageDErreur: erreur,
      messageDeSucces: succes,
    );
  }
}
