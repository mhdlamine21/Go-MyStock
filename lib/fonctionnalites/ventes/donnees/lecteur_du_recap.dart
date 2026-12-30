import "package:drift/drift.dart";

import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/services/calculateur_de_recap.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/types/montant.dart";

class VenteSignalee {
  const VenteSignalee({required this.heure, required this.total, required this.recap});

  final DateTime heure;
  final Montant total;
  final RecapDuJour recap;
}

class BilanDuJour {
  const BilanDuJour({required this.recap, required this.ventes});

  final RecapDuJour recap;
  final List<VenteSignalee> ventes;
}

class LecteurDuRecap {
  LecteurDuRecap(this._base);

  final BaseLocale _base;

  // reserve au gerant : « a perte » revele le cout
  Future<BilanDuJour?> lire({
    required String boutiqueId,
    required Role role,
    required DateTime depuis,
  }) async {
    if (role != Role.gerant) {
      return null;
    }
    final ventes = await (_base.select(_base.ventes)
          ..where(
            (table) =>
                table.boutiqueId.equals(boutiqueId) &
                table.creeLe.isBiggerOrEqualValue(depuis.toUtc()) &
                table.statut.equalsValue(StatutDeVente.validee),
          ))
        .get();

    final toutes = <LigneDuRecap>[];
    final signalees = <VenteSignalee>[];
    for (final vente in ventes) {
      final lignes = await _lignesDe(vente.id);
      toutes.addAll(lignes);
      final recap = CalculateurDeRecap.calculer(lignes);
      if (recap.ventesNegociees > 0 || recap.ventesAPerte > 0) {
        signalees.add(
          VenteSignalee(heure: vente.creeLe, total: Montant(vente.total), recap: recap),
        );
      }
    }
    return BilanDuJour(recap: CalculateurDeRecap.calculer(toutes), ventes: signalees);
  }

  Future<List<LigneDuRecap>> _lignesDe(String venteId) async {
    final lignes = await (_base.select(_base.lignesDeVente)
          ..where((table) => table.venteId.equals(venteId)))
        .get();
    final resultat = <LigneDuRecap>[];
    for (final ligne in lignes) {
      final cout = await _coutLePlusHaut(venteId, ligne.declinaisonId);
      final souhaite = ligne.prixSouhaite;
      Montant? prixSouhaite;
      if (souhaite != null) {
        prixSouhaite = Montant(souhaite);
      }
      resultat.add(
        LigneDuRecap(
          venteId: venteId,
          quantite: ligne.quantite,
          diviseurDePrix: ligne.diviseurDePrix,
          prixUnitaire: Montant(ligne.prixUnitaire),
          prixSouhaite: prixSouhaite,
          coutUnitaire: cout,
        ),
      );
    }
    return resultat;
  }

  // si la vente a pris dans plusieurs lots, on compare au plus cher
  Future<Montant?> _coutLePlusHaut(String venteId, String declinaisonId) async {
    final mouvements = await (_base.select(_base.mouvementsDeStock)
          ..where(
            (table) =>
                table.operationId.equals(venteId) & table.declinaisonId.equals(declinaisonId),
          ))
        .get();
    int? plusHaut;
    for (final mouvement in mouvements) {
      final lotId = mouvement.lotId;
      if (lotId == null) {
        continue;
      }
      final cout = await (_base.select(_base.coutsLots)
            ..where((table) => table.lotId.equals(lotId)))
          .getSingleOrNull();
      if (cout == null) {
        continue;
      }
      if (plusHaut == null || cout.coutUnitaire > plusHaut) {
        plusHaut = cout.coutUnitaire;
      }
    }
    if (plusHaut == null) {
      return null;
    }
    return Montant(plusHaut);
  }
}
