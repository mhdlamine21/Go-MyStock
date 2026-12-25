import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/rapports/domaine/entites/declaration_de_perte.dart";
import "package:go_mystock/fonctionnalites/rapports/domaine/entites/periode_de_rapport.dart";

@immutable
final class EtatDeLHistoriqueDesPertes {
  const EtatDeLHistoriqueDesPertes({
    this.periode = PeriodeDeRapport.septJours,
    this.declarations = const [],
    this.estEnChargement = true,
    this.messageDErreur,
  });

  final PeriodeDeRapport periode;
  final List<DeclarationDePerte> declarations;
  final bool estEnChargement;
  final String? messageDErreur;

  EtatDeLHistoriqueDesPertes copier({
    PeriodeDeRapport? periode,
    List<DeclarationDePerte>? declarations,
    bool? estEnChargement,
    String? messageDErreur,
    bool effacerErreur = false,
  }) {
    var erreur = messageDErreur ?? this.messageDErreur;
    if (effacerErreur) {
      erreur = messageDErreur;
    }
    return EtatDeLHistoriqueDesPertes(
      periode: periode ?? this.periode,
      declarations: declarations ?? this.declarations,
      estEnChargement: estEnChargement ?? this.estEnChargement,
      messageDErreur: erreur,
    );
  }
}
