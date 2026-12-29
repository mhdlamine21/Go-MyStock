import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/passerelle_d_identite.dart";

@immutable
final class EtatDesAppareils {
  const EtatDesAppareils({
    this.appareils = const [],
    this.invitation,
    this.estEnChargement = true,
    this.messageDErreur,
  });

  final List<AppareilDeLaBoutique> appareils;

  // dernier code genere : affiche une seule fois, jamais relu depuis le serveur
  final CodeDEnrolement? invitation;
  final bool estEnChargement;
  final String? messageDErreur;

  EtatDesAppareils copier({
    List<AppareilDeLaBoutique>? appareils,
    CodeDEnrolement? invitation,
    bool? estEnChargement,
    String? messageDErreur,
    bool effacerInvitation = false,
    bool effacerErreur = false,
  }) {
    var codeAGarder = invitation ?? this.invitation;
    if (effacerInvitation) {
      codeAGarder = invitation;
    }
    var erreur = messageDErreur ?? this.messageDErreur;
    if (effacerErreur) {
      erreur = messageDErreur;
    }
    return EtatDesAppareils(
      appareils: appareils ?? this.appareils,
      invitation: codeAGarder,
      estEnChargement: estEnChargement ?? this.estEnChargement,
      messageDErreur: erreur,
    );
  }
}
