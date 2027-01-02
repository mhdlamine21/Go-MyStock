import "dart:convert";

import "package:drift/drift.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/catalogue/donnees/unites_par_declinaison.dart";
import "package:go_mystock/fonctionnalites/stock/donnees/ecriture_des_mouvements.dart";
import "package:go_mystock/fonctionnalites/stock/donnees/mouvement_json.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/mouvement_de_stock.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/operation_en_attente.dart";
import "package:go_mystock/fonctionnalites/ventes/donnees/vente_json.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/depots/depot_de_ventes.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente_consultee.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

class DepotDeVentesLocal implements DepotDeVentes {
  DepotDeVentesLocal(this._base, this._horloge);

  final BaseLocale _base;
  final Horloge _horloge;

  @override
  Future<void> enregistrerVente({
    required Vente vente,
    required List<MouvementDeStock> mouvements,
  }) async {
    if (mouvements.isEmpty) {
      throw ArgumentError("une vente produit au moins un mouvement de stock");
    }
    for (final mouvement in mouvements) {
      if (mouvement.operationId != vente.id) {
        throw ArgumentError("le mouvement ${mouvement.id} n'appartient pas a la vente");
      }
    }

    // une seule transaction : vente, lignes, stock et operation de synchro ensemble ou rien
    await _base.transaction(() async {
      final operationExistante = await (_base.select(_base.operationsEnAttente)
            ..where((table) => table.id.equals(vente.id)))
          .getSingleOrNull();
      if (operationExistante != null) {
        return;
      }

      await _base.into(_base.ventes).insert(
            VentesCompanion.insert(
              id: vente.id,
              boutiqueId: vente.boutiqueId,
              emplacementId: vente.emplacementId,
              utilisateurId: vente.utilisateurId,
              creeLe: vente.creeLe.toUtc(),
              sousTotal: vente.sousTotal.francs,
              remiseMontant: vente.remiseMontant.francs,
              remisePourcentage: Value(vente.remisePourcentage),
              total: vente.total.francs,
              montantRecu: Value(vente.montantRecu?.francs),
              modeDePaiement: vente.modeDePaiement,
              clientNom: Value(vente.clientNom),
              statut: vente.statut,
              derogationMotif: Value(vente.motifDerogation),
              remiseApprouveePar: Value(vente.remiseApprouveePar),
            ),
            mode: InsertMode.insertOrIgnore,
          );

      for (final ligne in vente.lignes) {
        await _base.into(_base.lignesDeVente).insert(
              LignesDeVenteCompanion.insert(
                id: ligne.id,
                venteId: vente.id,
                declinaisonId: ligne.declinaisonId,
                libelle: ligne.libelle,
                quantite: ligne.quantite.unites,
                prixUnitaire: ligne.prixUnitaire.francs,
                prixSouhaite: Value(ligne.prixSouhaite?.francs),
                diviseurDePrix: Value(ligne.diviseurDePrix),
                totalLigne: ligne.totalLigne.francs,
                montantPaye: Value(ligne.montantPaye?.francs),
              ),
              mode: InsertMode.insertOrIgnore,
            );
      }

      await insererMouvements(_base, mouvements);

      final charge = jsonEncode({
        "vente": vente.versJson(),
        "mouvements": mouvements.map((mouvement) => mouvement.versJson()).toList(),
      });
      await _base.into(_base.operationsEnAttente).insert(
            OperationsEnAttenteCompanion.insert(
              id: vente.id,
              typeDOperation: TypeDOperation.vente,
              chargeJson: charge,
              statut: StatutOperation.enAttente,
              creeLe: _horloge.maintenant(),
            ),
          );
    });
  }

  @override
  Future<List<VenteConsultee>> ventesDepuis({
    required String boutiqueId,
    required DateTime debut,
  }) async {
    final ventes = await (_base.select(_base.ventes)
          ..where(
            (table) =>
                table.boutiqueId.equals(boutiqueId) &
                table.creeLe.isBiggerOrEqualValue(debut.toUtc()),
          )
          ..orderBy([(table) => OrderingTerm.desc(table.creeLe)]))
        .get();
    if (ventes.isEmpty) {
      return const [];
    }

    final identifiants = ventes.map((vente) => vente.id).toList();
    final lignes = await (_base.select(_base.lignesDeVente)
          ..where((table) => table.venteId.isIn(identifiants)))
        .get();
    final unites = await unitesParDeclinaison(_base);
    final lignesParVente = <String, List<LigneConsultee>>{};
    for (final ligne in lignes) {
      lignesParVente.putIfAbsent(ligne.venteId, () => []).add(_versLigneConsultee(ligne, unites));
    }

    return ventes
        .map((vente) => _versVenteConsultee(vente, lignesParVente[vente.id] ?? const []))
        .toList();
  }

  @override
  Future<VenteConsultee?> trouverVente(String venteId) async {
    final vente = await (_base.select(_base.ventes)..where((table) => table.id.equals(venteId)))
        .getSingleOrNull();
    if (vente == null) {
      return null;
    }
    final lignes = await (_base.select(_base.lignesDeVente)
          ..where((table) => table.venteId.equals(venteId)))
        .get();
    final unites = await unitesParDeclinaison(_base);
    return _versVenteConsultee(
      vente,
      lignes.map((ligne) => _versLigneConsultee(ligne, unites)).toList(),
    );
  }

  @override
  Future<List<MouvementDeStock>> mouvementsDeLaVente(String venteId) async {
    final lignes = await (_base.select(_base.mouvementsDeStock)
          ..where(
            (table) =>
                table.operationId.equals(venteId) &
                table.typeDeMouvement.equalsValue(TypeDeMouvement.vente),
          ))
        .get();

    final mouvements = <MouvementDeStock>[];
    for (final ligne in lignes) {
      final creation = MouvementDeStock.creer(
        id: ligne.id,
        boutiqueId: ligne.boutiqueId,
        emplacementId: ligne.emplacementId,
        declinaisonId: ligne.declinaisonId,
        lotId: ligne.lotId,
        type: ligne.typeDeMouvement,
        variation: Quantite(ligne.variation),
        horodatage: ligne.horodatage.toUtc(),
        utilisateurId: ligne.utilisateurId,
        operationId: ligne.operationId,
        motif: ligne.motif,
      );
      final mouvement = creation.valeurOuNull;
      if (mouvement != null) {
        mouvements.add(mouvement);
      }
    }
    return mouvements;
  }

  @override
  Future<void> enregistrerAnnulation({
    required String venteId,
    required String operationId,
    required List<MouvementDeStock> mouvements,
  }) async {
    if (mouvements.isEmpty) {
      throw ArgumentError("une annulation produit au moins un mouvement de stock");
    }
    for (final mouvement in mouvements) {
      if (mouvement.operationId != operationId) {
        throw ArgumentError("le mouvement ${mouvement.id} appartient a une autre operation");
      }
      if (mouvement.type != TypeDeMouvement.annulationDeVente) {
        throw ArgumentError("le mouvement ${mouvement.id} n'est pas une annulation de vente");
      }
    }

    await _base.transaction(() async {
      final operationExistante = await (_base.select(_base.operationsEnAttente)
            ..where((table) => table.id.equals(operationId)))
          .getSingleOrNull();
      if (operationExistante != null) {
        return;
      }

      final vente = await (_base.select(_base.ventes)..where((table) => table.id.equals(venteId)))
          .getSingleOrNull();
      if (vente == null) {
        throw StateError("la vente $venteId n'existe pas");
      }
      if (vente.statut == StatutDeVente.annulee) {
        return;
      }

      await (_base.update(_base.ventes)..where((table) => table.id.equals(venteId))).write(
        const VentesCompanion(statut: Value(StatutDeVente.annulee)),
      );
      await insererMouvements(_base, mouvements);

      // le serveur change aussi le statut de la vente : les autres telephones la voient annulee
      final charge = jsonEncode({
        "venteId": venteId,
        "mouvements": mouvements.map((mouvement) => mouvement.versJson()).toList(),
      });
      await _base.into(_base.operationsEnAttente).insert(
            OperationsEnAttenteCompanion.insert(
              id: operationId,
              typeDOperation: TypeDOperation.annulationDeVente,
              chargeJson: charge,
              statut: StatutOperation.enAttente,
              creeLe: _horloge.maintenant(),
            ),
          );
    });
  }

  LigneConsultee _versLigneConsultee(LigneDeVenteLocale ligne, Map<String, UniteDeBase> unites) {
    Montant? paye;
    if (ligne.montantPaye != null) {
      paye = Montant(ligne.montantPaye!);
    }
    return LigneConsultee(
      libelle: ligne.libelle,
      quantite: Quantite(ligne.quantite),
      diviseurDePrix: ligne.diviseurDePrix,
      totalLigne: Montant(ligne.totalLigne),
      unite: unites[ligne.declinaisonId],
      montantPaye: paye,
    );
  }

  VenteConsultee _versVenteConsultee(LigneVente vente, List<LigneConsultee> lignes) {
    Montant? recu;
    if (vente.montantRecu != null) {
      recu = Montant(vente.montantRecu!);
    }
    return VenteConsultee(
      id: vente.id,
      creeLe: vente.creeLe.toUtc(),
      utilisateurId: vente.utilisateurId,
      total: Montant(vente.total),
      montantRecu: recu,
      modeDePaiement: vente.modeDePaiement,
      statut: vente.statut,
      lignes: lignes,
      remiseApprouveePar: vente.remiseApprouveePar,
    );
  }
}
