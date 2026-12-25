import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/importation/domaine/entites/produit_a_importer.dart";

@immutable
final class EtatDImport {
  const EtatDImport({
    this.apercu,
    this.bilan,
    this.estEnTravail = false,
    this.messageDErreur,
  });

  final ApercuDImport? apercu;
  final BilanDImport? bilan;
  final bool estEnTravail;
  final String? messageDErreur;

  EtatDImport copier({bool? estEnTravail, String? messageDErreur, bool effacerErreur = false}) {
    var message = messageDErreur ?? this.messageDErreur;
    if (effacerErreur) {
      message = null;
    }
    return EtatDImport(
      apercu: apercu,
      bilan: bilan,
      estEnTravail: estEnTravail ?? this.estEnTravail,
      messageDErreur: message,
    );
  }
}
