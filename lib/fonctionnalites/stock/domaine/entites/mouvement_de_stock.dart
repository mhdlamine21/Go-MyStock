import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/noyau/types/erreur_metier.dart";
import "package:go_mystock/noyau/types/quantite.dart";
import "package:go_mystock/noyau/types/resultat.dart";

// ligne immuable du journal de stock : on n'efface jamais, on corrige par un nouveau mouvement
@immutable
final class MouvementDeStock {
  const MouvementDeStock._({
    required this.id,
    required this.boutiqueId,
    required this.emplacementId,
    required this.declinaisonId,
    required this.lotId,
    required this.type,
    required this.variation,
    required this.horodatage,
    required this.utilisateurId,
    required this.operationId,
    required this.motif,
  });

  final String id;
  final String boutiqueId;
  final String emplacementId;
  final String declinaisonId;
  final String? lotId;
  final TypeDeMouvement type;

  // variation signee : positive pour une entree, negative pour une sortie
  final Quantite variation;
  final DateTime horodatage;
  final String utilisateurId;

  // identifiant d'idempotence partage par toutes les lignes d'une meme operation
  final String operationId;
  final String? motif;

  static Resultat<MouvementDeStock> creer({
    required String id,
    required String boutiqueId,
    required String emplacementId,
    required String declinaisonId,
    required TypeDeMouvement type,
    required Quantite variation,
    required DateTime horodatage,
    required String utilisateurId,
    required String operationId,
    String? lotId,
    String? motif,
  }) {
    if (variation.estZero) {
      return const Echec<MouvementDeStock>(
        MouvementInvalide("la variation ne peut pas etre nulle"),
      );
    }
    if (type.sens == SensDuMouvement.entree && !variation.estPositive) {
      return Echec<MouvementDeStock>(MouvementInvalide("${type.name} doit augmenter le stock"));
    }
    if (type.sens == SensDuMouvement.sortie && !variation.estNegative) {
      return Echec<MouvementDeStock>(MouvementInvalide("${type.name} doit diminuer le stock"));
    }
    final motifNettoye = motif?.trim();
    final aUnMotif = motifNettoye != null && motifNettoye.isNotEmpty;
    if (type.exigeUnMotif && !aUnMotif) {
      return Echec<MouvementDeStock>(MouvementInvalide("${type.name} exige un motif"));
    }
    final mouvement = MouvementDeStock._(
      id: id,
      boutiqueId: boutiqueId,
      emplacementId: emplacementId,
      declinaisonId: declinaisonId,
      lotId: lotId,
      type: type,
      variation: variation,
      horodatage: horodatage,
      utilisateurId: utilisateurId,
      operationId: operationId,
      motif: motifNettoye,
    );
    return Succes<MouvementDeStock>(mouvement);
  }
}
