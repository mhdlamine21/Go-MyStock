import "package:flutter/material.dart";

import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/bilan_de_synchro.dart";
import "package:go_mystock/noyau/composants/nom_icone.dart";
import "package:go_mystock/noyau/composants/pastille_statut.dart";

// indicateur honnete : il dit combien d'operations attendent, jamais un simple « ok »
class IndicateurSynchro extends StatelessWidget {
  const IndicateurSynchro({super.key, required this.etat, required this.estEnLigne});

  final EtatDeSynchro? etat;
  final bool estEnLigne;

  @override
  Widget build(BuildContext context) {
    final lecture = etat;
    if (lecture != null && lecture.aBesoinDuGerant) {
      return PastilleStatut(
        texte: "${lecture.nombreBloquees} à vérifier",
        type: TypeDePastille.erreur,
        icone: NomIcone.synchro,
      );
    }
    if (!estEnLigne) {
      final enAttente = lecture?.nombreEnAttente ?? 0;
      return PastilleStatut(
        texte: _texteHorsLigne(enAttente),
        type: TypeDePastille.neutre,
        icone: NomIcone.horsLigne,
      );
    }
    if (lecture != null && lecture.nombreEnAttente > 0) {
      return PastilleStatut(
        texte: "${lecture.nombreEnAttente} à envoyer",
        type: TypeDePastille.info,
        icone: NomIcone.synchro,
      );
    }
    return const PastilleStatut(
      texte: "À jour",
      type: TypeDePastille.succes,
      icone: NomIcone.enLigne,
    );
  }

  String _texteHorsLigne(int enAttente) {
    if (enAttente == 0) {
      return "Hors ligne";
    }
    return "Hors ligne, $enAttente en attente";
  }
}
