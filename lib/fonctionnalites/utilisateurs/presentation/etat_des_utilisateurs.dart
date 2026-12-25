import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/authentification/domaine/entites/utilisateur.dart";

@immutable
final class EtatDesUtilisateurs {
  const EtatDesUtilisateurs({
    this.utilisateurs = const [],
    this.identifiantsSansCode = const {},
    this.estEnChargement = true,
    this.messageDErreur,
    this.messageDeSucces,
  });

  final List<Utilisateur> utilisateurs;

  // comptes venus d'un autre telephone, sans code secret ici : le gerant doit le definir
  final Set<String> identifiantsSansCode;
  final bool estEnChargement;
  final String? messageDErreur;
  final String? messageDeSucces;

  EtatDesUtilisateurs copier({
    List<Utilisateur>? utilisateurs,
    Set<String>? identifiantsSansCode,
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
    return EtatDesUtilisateurs(
      utilisateurs: utilisateurs ?? this.utilisateurs,
      identifiantsSansCode: identifiantsSansCode ?? this.identifiantsSansCode,
      estEnChargement: estEnChargement ?? this.estEnChargement,
      messageDErreur: erreur,
      messageDeSucces: succes,
    );
  }
}
