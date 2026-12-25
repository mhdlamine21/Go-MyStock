import "package:drift/drift.dart";

import "package:go_mystock/fonctionnalites/cloture/domaine/depots/depot_de_clotures.dart";
import "package:go_mystock/fonctionnalites/cloture/domaine/entites/cloture_de_caisse.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";
import "package:go_mystock/noyau/types/montant.dart";

// NOTE: les clotures restent locales a l'appareil tant que la synchro des clotures n'existe pas
class DepotDeCloturesLocal implements DepotDeClotures {
  DepotDeCloturesLocal(this._base);

  final BaseLocale _base;

  @override
  Future<void> enregistrer(ClotureDeCaisse cloture) async {
    await _base.into(_base.clotures).insert(
          CloturesCompanion.insert(
            id: cloture.id,
            boutiqueId: cloture.boutiqueId,
            emplacementId: cloture.emplacementId,
            utilisateurId: cloture.utilisateurId,
            jour: cloture.jour.formaterIso(),
            nombreDeVentes: cloture.nombreDeVentes,
            totalDesVentes: cloture.totalDesVentes.francs,
            fondDeCaisse: cloture.fondDeCaisse.francs,
            especesAttendues: cloture.especesAttendues.francs,
            especesComptees: cloture.especesComptees.francs,
            creeLe: cloture.creeLe.toUtc(),
            note: Value(cloture.note),
          ),
        );
  }

  @override
  Future<List<ClotureDeCaisse>> listerEntre({
    required String boutiqueId,
    required DateCalendaire premierJour,
    required DateCalendaire dernierJour,
  }) async {
    // le format AAAA-MM-JJ se trie comme les dates : la comparaison de texte suffit
    final requete = _base.select(_base.clotures)
      ..where(
        (table) =>
            table.boutiqueId.equals(boutiqueId) &
            table.jour.isBiggerOrEqualValue(premierJour.formaterIso()) &
            table.jour.isSmallerOrEqualValue(dernierJour.formaterIso()),
      )
      ..orderBy([
        (table) => OrderingTerm.desc(table.jour),
        (table) => OrderingTerm.desc(table.creeLe),
        (table) => OrderingTerm.desc(table.id),
      ]);
    final lignes = await requete.get();
    final clotures = <ClotureDeCaisse>[];
    for (final ligne in lignes) {
      final cloture = _versCloture(ligne);
      if (cloture != null) {
        clotures.add(cloture);
      }
    }
    return clotures;
  }

  @override
  Future<ClotureDeCaisse?> dernierePourLeJour({
    required String boutiqueId,
    required DateCalendaire jour,
  }) async {
    final requete = _base.select(_base.clotures)
      ..where(
        (table) => table.boutiqueId.equals(boutiqueId) & table.jour.equals(jour.formaterIso()),
      )
      ..orderBy([
        (table) => OrderingTerm.desc(table.creeLe),
        (table) => OrderingTerm.desc(table.id),
      ])
      ..limit(1);
    final ligne = await requete.getSingleOrNull();
    if (ligne == null) {
      return null;
    }
    return _versCloture(ligne);
  }

  ClotureDeCaisse? _versCloture(LigneCloture ligne) {
    final analyse = DateCalendaire.analyser(ligne.jour).valeurOuNull;
    if (analyse == null) {
      return null;
    }
    return ClotureDeCaisse(
      id: ligne.id,
      boutiqueId: ligne.boutiqueId,
      emplacementId: ligne.emplacementId,
      utilisateurId: ligne.utilisateurId,
      jour: analyse,
      nombreDeVentes: ligne.nombreDeVentes,
      totalDesVentes: Montant(ligne.totalDesVentes),
      fondDeCaisse: Montant(ligne.fondDeCaisse),
      especesAttendues: Montant(ligne.especesAttendues),
      especesComptees: Montant(ligne.especesComptees),
      creeLe: ligne.creeLe.toUtc(),
      note: ligne.note,
    );
  }
}
