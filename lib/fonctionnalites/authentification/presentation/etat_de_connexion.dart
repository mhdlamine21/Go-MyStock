import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/authentification/domaine/entites/utilisateur.dart";

enum PhaseDeConnexion {
  chargement,
  configuration,
  verificationEmail,
  detailsBoutique,
  choixUtilisateur,
  saisieDuPin,
  nouveauCode,
}

@immutable
final class EtatDeConnexion {
  const EtatDeConnexion({
    this.phase = PhaseDeConnexion.chargement,
    this.utilisateurs = const [],
    this.identifiantsSansCode = const {},
    this.utilisateurChoisi,
    this.chiffresSaisis = "",
    this.messageDErreur,
    this.messageDInfo,
    this.emailEnAttente,
    this.nomPropose,
    this.estEnVerification = false,
  });

  final PhaseDeConnexion phase;
  final List<Utilisateur> utilisateurs;

  // comptes recus d'un autre telephone : ils attendent que le gerant definisse leur code ici
  final Set<String> identifiantsSansCode;
  final Utilisateur? utilisateurChoisi;

  // le code n'est jamais journalise ni affiche : l'ecran ne montre que des points
  final String chiffresSaisis;
  final String? messageDErreur;
  final String? messageDInfo;
  final String? emailEnAttente;
  final String? nomPropose;
  final bool estEnVerification;

  EtatDeConnexion copier({
    PhaseDeConnexion? phase,
    List<Utilisateur>? utilisateurs,
    Set<String>? identifiantsSansCode,
    Utilisateur? utilisateurChoisi,
    bool effacerUtilisateur = false,
    String? chiffresSaisis,
    String? messageDErreur,
    bool effacerErreur = false,
    String? messageDInfo,
    bool effacerInfo = false,
    String? emailEnAttente,
    String? nomPropose,
    bool? estEnVerification,
  }) {
    var choisi = utilisateurChoisi ?? this.utilisateurChoisi;
    if (effacerUtilisateur) {
      choisi = null;
    }
    var erreur = messageDErreur ?? this.messageDErreur;
    if (effacerErreur) {
      erreur = null;
    }
    var info = messageDInfo ?? this.messageDInfo;
    if (effacerInfo) {
      info = null;
    }
    return EtatDeConnexion(
      phase: phase ?? this.phase,
      utilisateurs: utilisateurs ?? this.utilisateurs,
      identifiantsSansCode: identifiantsSansCode ?? this.identifiantsSansCode,
      utilisateurChoisi: choisi,
      chiffresSaisis: chiffresSaisis ?? this.chiffresSaisis,
      messageDErreur: erreur,
      messageDInfo: info,
      emailEnAttente: emailEnAttente ?? this.emailEnAttente,
      nomPropose: nomPropose ?? this.nomPropose,
      estEnVerification: estEnVerification ?? this.estEnVerification,
    );
  }
}
