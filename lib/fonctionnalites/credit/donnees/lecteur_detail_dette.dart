import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/authentification/presentation/libelles_de_role.dart";
import "package:go_mystock/fonctionnalites/credit/domaine/entites/client_credit.dart";
import "package:go_mystock/fonctionnalites/credit/domaine/services/repartition_paiements_dette.dart";
import "package:go_mystock/fonctionnalites/facturation/domaine/entites/facture.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente.dart";
import "package:go_mystock/fonctionnalites/ventes/presentation/formatage_d_historique.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

final class DetailVenteDette {
  const DetailVenteDette({
    required this.vente,
    required this.nomBoutique,
    required this.nomVendeur,
    required this.roleVendeur,
    required this.repartition,
  });

  final Vente vente;
  final String nomBoutique;
  final String nomVendeur;
  final Role roleVendeur;
  final ResultatRepartitionDette repartition;

  FactureBoutique construireFacture({required String nomClient}) {
    return FactureBoutique(
      numero: vente.id,
      nomBoutique: nomBoutique,
      nomClient: nomClient,
      nomCaissier: nomVendeur,
      roleCaissier: LibellesDeRole.pour(roleVendeur),
      dateEmission: vente.creeLe,
      remise: vente.remiseMontant,
      montantPaye: repartition.totalPaye,
      lignes: [
        for (final etatLigne in repartition.lignes)
          LigneDeFacture(
            libelle: etatLigne.ligne.libelle,
            quantite: etatLigne.ligne.quantite.unites,
            prixUnitaire: etatLigne.ligne.prixUnitaire,
            diviseurDePrix: etatLigne.ligne.diviseurDePrix,
            unite: FormatageDHistorique.quantite(
              etatLigne.ligne.quantite,
              etatLigne.ligne.diviseurDePrix,
            ),
            etat: etatLigne.statut,
            totalConvenu: etatLigne.ligne.totalLigne,
          ),
      ],
    );
  }
}

class LecteurDetailDette {
  LecteurDetailDette(this._base);

  final BaseLocale _base;

  Future<DetailVenteDette?> chargerPourDette(ResumeDette resume) async {
    final venteId = resume.dette.venteId;
    if (venteId == null || venteId.isEmpty) {
      return null;
    }
    final ligneVente = await (_base.select(_base.ventes)
          ..where((table) => table.id.equals(venteId)))
        .getSingleOrNull();
    if (ligneVente == null) {
      return null;
    }
    final lignesDb = await (_base.select(_base.lignesDeVente)
          ..where((table) => table.venteId.equals(venteId)))
        .get();
    final boutique = await (_base.select(_base.boutiques)
          ..where((table) => table.id.equals(ligneVente.boutiqueId)))
        .getSingleOrNull();
    final vendeur = await (_base.select(_base.utilisateurs)
          ..where((table) => table.id.equals(ligneVente.utilisateurId)))
        .getSingleOrNull();

    final lignes = <LigneDeVente>[];
    for (final lv in lignesDb) {
      Montant? prixSouhaite;
      if (lv.prixSouhaite != null) {
        prixSouhaite = Montant(lv.prixSouhaite!);
      }
      Montant? montantPaye;
      if (lv.montantPaye != null) {
        montantPaye = Montant(lv.montantPaye!);
      }
      lignes.add(
        LigneDeVente(
          id: lv.id,
          declinaisonId: lv.declinaisonId,
          libelle: lv.libelle,
          quantite: Quantite(lv.quantite),
          prixUnitaire: Montant(lv.prixUnitaire),
          prixSouhaite: prixSouhaite,
          diviseurDePrix: lv.diviseurDePrix,
          totalLigne: Montant(lv.totalLigne),
          montantPaye: montantPaye,
          allocations: const [],
        ),
      );
    }

    Montant? montantRecu;
    if (ligneVente.montantRecu != null) {
      montantRecu = Montant(ligneVente.montantRecu!);
    }

    final vente = Vente(
      id: ligneVente.id,
      boutiqueId: ligneVente.boutiqueId,
      emplacementId: ligneVente.emplacementId,
      utilisateurId: ligneVente.utilisateurId,
      creeLe: ligneVente.creeLe,
      lignes: lignes,
      sousTotal: Montant(ligneVente.sousTotal),
      remiseMontant: Montant(ligneVente.remiseMontant),
      remisePourcentage: ligneVente.remisePourcentage,
      total: Montant(ligneVente.total),
      montantRecu: montantRecu,
      modeDePaiement: ligneVente.modeDePaiement,
      statut: ligneVente.statut,
      clientNom: ligneVente.clientNom,
      motifDerogation: ligneVente.derogationMotif,
      remiseApprouveePar: ligneVente.remiseApprouveePar,
    );

    final repartition = RepartitionPaiementsDette.calculer(
      lignes: lignes,
      totalVente: vente.total,
      montantRecuInitial: vente.argentRecu,
      paiementsUlterieurs: resume.montantPaye,
    );

    return DetailVenteDette(
      vente: vente,
      nomBoutique: boutique?.nom ?? "Go MyStock",
      nomVendeur: vendeur?.nom ?? "Vendeur",
      roleVendeur: vendeur?.role ?? Role.vendeur,
      repartition: repartition,
    );
  }
}

final fournisseurLecteurDetailDette = Provider<LecteurDetailDette>((ref) {
  return LecteurDetailDette(ref.watch(fournisseurBaseLocale));
});
