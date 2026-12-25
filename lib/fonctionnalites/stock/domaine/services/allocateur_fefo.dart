import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/stock/domaine/entites/lot.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";
import "package:go_mystock/noyau/types/erreur_metier.dart";
import "package:go_mystock/noyau/types/quantite.dart";
import "package:go_mystock/noyau/types/resultat.dart";

@immutable
final class LigneDAllocation {
  const LigneDAllocation({required this.lotId, required this.quantite});

  // null signifie : quantite vendue sans lot connu
  final String? lotId;
  final Quantite quantite;
}

@immutable
final class PlanDAllocation {
  const PlanDAllocation({
    required this.lignes,
    required this.depassement,
    required this.lotDuDepassementId,
    required this.lotsExpiresIgnores,
  });

  // quantites prises dans le stock reel, dans l'ordre fefo
  final List<LigneDAllocation> lignes;

  // quantite demandee au-dela du stock utilisable : la vente reste possible
  final Quantite depassement;
  final String? lotDuDepassementId;

  // lots expires qui avaient du stock mais que le vendeur n'a pas le droit de vendre
  final List<LotDisponible> lotsExpiresIgnores;

  bool get aUnDepassement => depassement.estPositive;

  // le stock valide ne suffit pas alors que des lots expires existent en rayon
  bool get estBloqueParPeremption => aUnDepassement && lotsExpiresIgnores.isNotEmpty;

  Quantite get totalAlloue {
    var total = Quantite.zero;
    for (final ligne in lignes) {
      total = total + ligne.quantite;
    }
    return total;
  }

  // lignes a transformer en mouvements : le depassement est ajoute au lot designe
  List<LigneDAllocation> get lignesAEnregistrer {
    if (!aUnDepassement) {
      return lignes;
    }
    final resultat = <LigneDAllocation>[];
    var estDepassementImpute = false;
    for (final ligne in lignes) {
      final estLotDuDepassement = !estDepassementImpute && ligne.lotId == lotDuDepassementId;
      if (estLotDuDepassement) {
        resultat.add(LigneDAllocation(lotId: ligne.lotId, quantite: ligne.quantite + depassement));
        estDepassementImpute = true;
        continue;
      }
      resultat.add(ligne);
    }
    if (!estDepassementImpute) {
      resultat.add(LigneDAllocation(lotId: lotDuDepassementId, quantite: depassement));
    }
    return resultat;
  }
}

// first expired, first out : on vend d'abord le lot qui expire le plus tot
abstract final class AllocateurFefo {
  static Resultat<PlanDAllocation> allouer({
    required Iterable<LotDisponible> lots,
    required Quantite demandee,
    required DateCalendaire aujourdhui,
    bool autoriserLotsExpires = false,
  }) {
    if (!demandee.estPositive) {
      return const Echec<PlanDAllocation>(
        QuantiteInvalide("la quantite demandee doit etre positive"),
      );
    }

    final lotsAvecStock = lots.where((lotDisponible) => lotDisponible.stock.estPositive).toList();
    lotsAvecStock.sort(_comparerParOrdreFefo);

    final lotsUtilisables = <LotDisponible>[];
    final lotsExpiresIgnores = <LotDisponible>[];
    for (final lotDisponible in lotsAvecStock) {
      final estExpire = lotDisponible.lot.estExpire(aujourdhui);
      if (estExpire && !autoriserLotsExpires) {
        lotsExpiresIgnores.add(lotDisponible);
        continue;
      }
      lotsUtilisables.add(lotDisponible);
    }

    final lignes = <LigneDAllocation>[];
    var restant = demandee;
    for (final lotDisponible in lotsUtilisables) {
      if (!restant.estPositive) {
        break;
      }
      final prise = Quantite.minimum(restant, lotDisponible.stock);
      lignes.add(LigneDAllocation(lotId: lotDisponible.lot.id, quantite: prise));
      restant = restant - prise;
    }

    // le depassement est impute au dernier lot servi, ou a aucun lot s'il n'y en a pas
    String? lotDuDepassementId;
    if (restant.estPositive && lignes.isNotEmpty) {
      lotDuDepassementId = lignes.last.lotId;
    }

    return Succes<PlanDAllocation>(
      PlanDAllocation(
        lignes: lignes,
        depassement: restant,
        lotDuDepassementId: lotDuDepassementId,
        lotsExpiresIgnores: lotsExpiresIgnores,
      ),
    );
  }

  // ordre : date de peremption croissante, les lots sans date en dernier,
  // puis reception la plus ancienne, puis identifiant pour un ordre stable
  static int _comparerParOrdreFefo(LotDisponible premier, LotDisponible second) {
    final datePremier = premier.lot.datePeremption;
    final dateSecond = second.lot.datePeremption;
    if (datePremier != null && dateSecond != null) {
      final comparaisonDesDates = datePremier.compareTo(dateSecond);
      if (comparaisonDesDates != 0) {
        return comparaisonDesDates;
      }
    }
    if (datePremier != null && dateSecond == null) {
      return -1;
    }
    if (datePremier == null && dateSecond != null) {
      return 1;
    }
    final comparaisonDesReceptions = premier.lot.dateDeReception.compareTo(
      second.lot.dateDeReception,
    );
    if (comparaisonDesReceptions != 0) {
      return comparaisonDesReceptions;
    }
    return premier.lot.id.compareTo(second.lot.id);
  }
}
