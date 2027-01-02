import "package:meta/meta.dart";

@immutable
final class EtatDeLaSynchroAuto {
  const EtatDeLaSynchroAuto({
    this.estEnCours = false,
    this.estHorsLigne = false,
    this.nombreEnAttente = 0,
    this.nombreBloquees = 0,
    this.derniereReussiteLe,
    this.message,
    this.aBesoinDeReconnexion = false,
  });

  final bool estEnCours;
  final bool estHorsLigne;
  final int nombreEnAttente;
  final int nombreBloquees;
  final DateTime? derniereReussiteLe;

  // raison de la derniere passe incomplete, null quand tout va bien
  final String? message;
  final bool aBesoinDeReconnexion;

  bool get estAJour =>
      nombreEnAttente == 0 && nombreBloquees == 0 && message == null && !estHorsLigne;

  EtatDeLaSynchroAuto copier({
    bool? estEnCours,
    bool? estHorsLigne,
    int? nombreEnAttente,
    int? nombreBloquees,
    DateTime? derniereReussiteLe,
    String? message,
    bool? aBesoinDeReconnexion,
    bool effacerMessage = false,
  }) {
    var texte = message ?? this.message;
    if (effacerMessage) {
      texte = null;
    }
    return EtatDeLaSynchroAuto(
      estEnCours: estEnCours ?? this.estEnCours,
      estHorsLigne: estHorsLigne ?? this.estHorsLigne,
      nombreEnAttente: nombreEnAttente ?? this.nombreEnAttente,
      nombreBloquees: nombreBloquees ?? this.nombreBloquees,
      derniereReussiteLe: derniereReussiteLe ?? this.derniereReussiteLe,
      message: texte,
      aBesoinDeReconnexion: aBesoinDeReconnexion ?? this.aBesoinDeReconnexion,
    );
  }
}
