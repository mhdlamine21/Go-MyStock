import "dart:convert";

import "package:drift/drift.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/credit/domaine/cas_d_usage/enregistrer_vente_avec_credit.dart";
import "package:go_mystock/fonctionnalites/credit/domaine/entites/client_credit.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/mouvement_de_stock.dart";
import "package:go_mystock/fonctionnalites/stock/donnees/ecriture_des_mouvements.dart";
import "package:go_mystock/fonctionnalites/stock/donnees/mouvement_json.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/operation_en_attente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente.dart";
import "package:go_mystock/fonctionnalites/ventes/donnees/vente_json.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/temps/horloge.dart";

class ExecuteurVenteCreditLocal implements ExecuteurVenteCredit {
  ExecuteurVenteCreditLocal(this._base, this._horloge);

  final BaseLocale _base;
  final Horloge _horloge;

  // une seule transaction SQLite : vente, lignes, mouvements, client, dette et file synchro
  @override
  Future<void> enregistrerAtomiquement({
    required Vente vente,
    required List<MouvementDeStock> mouvements,
    ClientCredit? nouveauClient,
    Dette? nouvelleDette,
  }) async {
    await _base.transaction(() async {
      final existante = await (_base.select(_base.operationsEnAttente)
            ..where((t) => t.id.equals(vente.id)))
          .getSingleOrNull();
      if (existante != null) {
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
              montantRecu: Value(vente.argentRecu.francs),
              modeDePaiement: vente.modeDePaiement,
              clientNom: Value(vente.clientNom),
              statut: vente.statut,
              derogationMotif: Value(vente.motifDerogation),
              remiseApprouveePar: Value(vente.remiseApprouveePar),
            ),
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
                montantPaye: Value(ligne.paye.francs),
              ),
            );
      }

      await insererMouvements(_base, mouvements);

      if (nouveauClient != null) {
        await _base.into(_base.clients).insert(
              ClientsCompanion.insert(
                id: nouveauClient.id,
                boutiqueId: nouveauClient.boutiqueId,
                nom: nouveauClient.nom,
                telephone: nouveauClient.telephone,
                plafondCredit: Value(nouveauClient.plafondCredit.francs),
                creeLe: nouveauClient.creeLe.toUtc(),
              ),
            );
      }

      if (nouvelleDette != null) {
        await _base.into(_base.dettes).insert(
              DettesCompanion.insert(
                id: nouvelleDette.id,
                boutiqueId: nouvelleDette.boutiqueId,
                clientId: nouvelleDette.clientId,
                venteId: Value(nouvelleDette.venteId),
                montantInitial: nouvelleDette.montantInitial.francs,
                echeance: Value(nouvelleDette.echeance?.toUtc()),
                statut: nouvelleDette.statut,
                motifAnnulation: Value(nouvelleDette.motifAnnulation),
                annuleePar: Value(nouvelleDette.annuleePar),
                creeLe: nouvelleDette.creeLe.toUtc(),
              ),
            );
      }

      final charge = jsonEncode({
        "vente": vente.versJson(),
        "mouvements": mouvements.map((m) => m.versJson()).toList(),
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
}

final fournisseurEnregistrerVenteAvecCredit = Provider<EnregistrerVenteAvecCredit>((ref) {
  return EnregistrerVenteAvecCredit(
    depotDeStock: ref.watch(fournisseurDepotDeStock),
    depotDeCredit: ref.watch(fournisseurDepotDeCredit),
    gererLeCredit: ref.watch(fournisseurGererLeCredit),
    executeur: ExecuteurVenteCreditLocal(
      ref.watch(fournisseurBaseLocale),
      ref.watch(fournisseurHorloge),
    ),
    horloge: ref.watch(fournisseurHorloge),
    generateur: ref.watch(fournisseurGenerateurDIdentifiants),
  );
});
