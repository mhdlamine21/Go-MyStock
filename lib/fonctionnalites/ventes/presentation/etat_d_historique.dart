import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente_consultee.dart";
import "package:go_mystock/noyau/types/montant.dart";

@immutable
final class EtatDHistorique {
  const EtatDHistorique({
    this.ventes = const [],
    this.estEnChargement = true,
    this.messageDErreur,
    this.messageDeSucces,
  });

  final List<VenteConsultee> ventes;
  final bool estEnChargement;
  final String? messageDErreur;
  final String? messageDeSucces;

  // une vente annulee ne compte pas dans le chiffre du jour
  Montant get totalDuJour {
    var total = Montant.zero;
    for (final vente in ventes) {
      if (!vente.estAnnulee) {
        total = total + vente.total;
      }
    }
    return total;
  }

  int get nombreDeVentesValidees => ventes.where((vente) => !vente.estAnnulee).length;

  EtatDHistorique copier({
    List<VenteConsultee>? ventes,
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
    return EtatDHistorique(
      ventes: ventes ?? this.ventes,
      estEnChargement: estEnChargement ?? this.estEnChargement,
      messageDErreur: erreur,
      messageDeSucces: succes,
    );
  }
}
