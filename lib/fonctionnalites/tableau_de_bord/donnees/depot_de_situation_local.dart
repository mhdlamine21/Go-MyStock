import "package:drift/drift.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/lot.dart";
import "package:go_mystock/fonctionnalites/tableau_de_bord/domaine/depots/depot_de_situation.dart";
import "package:go_mystock/fonctionnalites/tableau_de_bord/domaine/entites/situation_de_boutique.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

class DepotDeSituationLocal implements DepotDeSituation {
  DepotDeSituationLocal(this._base);

  final BaseLocale _base;

  static const String _REQUETE_DECLINAISONS = """
    SELECT
      d.id AS declinaison_id,
      p.nom AS produit_nom,
      d.libelle AS declinaison_libelle,
      d.seuil_d_alerte AS seuil_d_alerte,
      d.code_barres AS code_barres,
      p.unite_de_base AS unite_de_base
    FROM declinaisons d
    JOIN produits p ON p.id = d.produit_id
    WHERE p.boutique_id = ? AND p.est_archive = 0 AND d.est_archive = 0
    ORDER BY p.nom, d.libelle
  """;

  // le stock d'un lot est la somme de ses mouvements, le cout vient de la table a part
  static const String _REQUETE_LOTS = """
    SELECT
      l.id AS lot_id,
      l.declinaison_id AS declinaison_id,
      l.numero_de_lot AS numero_de_lot,
      l.date_de_reception AS date_de_reception,
      l.date_peremption AS date_peremption,
      c.cout_unitaire AS cout_unitaire,
      COALESCE(SUM(m.variation), 0) AS stock
    FROM lots l
    JOIN declinaisons d ON d.id = l.declinaison_id
    JOIN produits p ON p.id = d.produit_id
    LEFT JOIN couts_lots c ON c.lot_id = l.id
    LEFT JOIN mouvements_de_stock m ON m.lot_id = l.id
    WHERE p.boutique_id = ?
    GROUP BY l.id
  """;

  // inclut les mouvements sans lot, que le stock par lot ne voit pas
  static const String _REQUETE_STOCKS_TOTAUX = """
    SELECT declinaison_id, COALESCE(SUM(variation), 0) AS total
    FROM mouvements_de_stock
    WHERE boutique_id = ?
    GROUP BY declinaison_id
  """;

  @override
  Future<SituationDeBoutique> lire({
    required String boutiqueId,
    required DateCalendaire jour,
  }) async {
    final variables = [Variable.withString(boutiqueId)];
    final lignesDeclinaisons = await _base
        .customSelect(_REQUETE_DECLINAISONS, variables: variables, readsFrom: {
          _base.declinaisons,
          _base.produits,
        })
        .get();
    final lignesLots = await _base
        .customSelect(_REQUETE_LOTS, variables: variables, readsFrom: {
          _base.lots,
          _base.declinaisons,
          _base.produits,
          _base.coutsLots,
          _base.mouvementsDeStock,
        })
        .get();
    final lignesStocks = await _base
        .customSelect(_REQUETE_STOCKS_TOTAUX, variables: variables, readsFrom: {
          _base.mouvementsDeStock,
        })
        .get();

    final stocksTotaux = <String, int>{};
    for (final ligne in lignesStocks) {
      stocksTotaux[ligne.read<String>("declinaison_id")] = ligne.read<int>("total");
    }

    final lotsParDeclinaison = <String, List<SituationDeLot>>{};
    for (final ligne in lignesLots) {
      final declinaisonId = ligne.read<String>("declinaison_id");
      lotsParDeclinaison
          .putIfAbsent(declinaisonId, () => [])
          .add(_versSituationDeLot(ligne, declinaisonId));
    }

    final declinaisons = <SituationDeDeclinaison>[];
    for (final ligne in lignesDeclinaisons) {
      final declinaisonId = ligne.read<String>("declinaison_id");
      final seuil = ligne.read<int?>("seuil_d_alerte");
      final unite = UniteDeBase.values.byName(ligne.read<String>("unite_de_base"));
      Quantite? seuilDAlerte;
      if (seuil != null) {
        seuilDAlerte = Quantite(seuil);
      }
      final nomDuProduit = ligne.read<String>("produit_nom");
      final libelleDeDeclinaison = ligne.read<String>("declinaison_libelle");
      declinaisons.add(
        SituationDeDeclinaison(
          declinaisonId: declinaisonId,
          libelle: "$nomDuProduit $libelleDeDeclinaison",
          stockTotal: Quantite(stocksTotaux[declinaisonId] ?? 0),
          lots: lotsParDeclinaison[declinaisonId] ?? const [],
          diviseurDePrix: unite.diviseurDePrix,
          unite: unite,
          seuilDAlerte: seuilDAlerte,
          codeBarres: ligne.read<String?>("code_barres"),
        ),
      );
    }

    final ventes = await _ventesValideesDuJour(boutiqueId, jour);
    var total = Montant.zero;
    for (final vente in ventes) {
      total = total + Montant(vente.montantRecu ?? vente.total);
    }
    return SituationDeBoutique(
      declinaisons: declinaisons,
      ventesDuJour: total,
      nombreDeVentesDuJour: ventes.length,
    );
  }

  // le senegal est en utc sans heure d'ete : le jour local commence a minuit utc
  Future<List<LigneVente>> _ventesValideesDuJour(String boutiqueId, DateCalendaire jour) {
    final debut = DateTime.utc(jour.annee, jour.mois, jour.jour);
    final fin = debut.add(const Duration(days: 1));
    return (_base.select(_base.ventes)
          ..where(
            (table) =>
                table.boutiqueId.equals(boutiqueId) &
                table.statut.equalsValue(StatutDeVente.validee) &
                table.creeLe.isBiggerOrEqualValue(debut) &
                table.creeLe.isSmallerThanValue(fin),
          ))
        .get();
  }

  SituationDeLot _versSituationDeLot(QueryRow ligne, String declinaisonId) {
    final textePeremption = ligne.read<String?>("date_peremption");
    DateCalendaire? datePeremption;
    if (textePeremption != null) {
      datePeremption = DateCalendaire.analyser(textePeremption).valeurOuNull;
    }
    final cout = ligne.read<int?>("cout_unitaire");
    Montant? coutUnitaire;
    if (cout != null) {
      coutUnitaire = Montant(cout);
    }
    return SituationDeLot(
      lot: Lot(
        id: ligne.read<String>("lot_id"),
        declinaisonId: declinaisonId,
        numeroDeLot: ligne.read<String>("numero_de_lot"),
        dateDeReception: DateTime.parse(ligne.read<String>("date_de_reception")).toUtc(),
        datePeremption: datePeremption,
      ),
      stock: Quantite(ligne.read<int>("stock")),
      coutUnitaire: coutUnitaire,
    );
  }
}
