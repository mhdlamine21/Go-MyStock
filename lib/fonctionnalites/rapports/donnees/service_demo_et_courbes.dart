import "package:drift/drift.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/rapports/domaine/entites/donnees_de_courbes.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/mode_de_paiement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/securite/politique_de_permissions.dart";
import "package:go_mystock/noyau/securite/role.dart";

const String BOUTIQUE_DEMO_ID = "boutique-demo";
const String EMPLACEMENT_DEMO_ID = "emplacement-demo";

// boutique de demonstration separee : ne modifie jamais les vraies donnees
class ServiceDeDemonstration {
  ServiceDeDemonstration(this._base);

  final BaseLocale _base;

  Future<bool> existe() async {
    final ligne = await (_base.select(_base.boutiques)
          ..where((table) => table.id.equals(BOUTIQUE_DEMO_ID)))
        .getSingleOrNull();
    return ligne != null;
  }

  Future<void> creer(DateTime maintenant) async {
    final utc = maintenant.toUtc();
    await effacer();
    await _base.transaction(() async {
      await _base.into(_base.boutiques).insert(
            BoutiquesCompanion.insert(
              id: BOUTIQUE_DEMO_ID,
              nom: "Boutique Démo Téranga",
              creeLe: utc,
            ),
          );
      await _base.into(_base.emplacements).insert(
            EmplacementsCompanion.insert(
              id: EMPLACEMENT_DEMO_ID,
              boutiqueId: BOUTIQUE_DEMO_ID,
              nom: "Magasin Démo",
            ),
          );
      await _base.into(_base.utilisateurs).insert(
            UtilisateursCompanion.insert(
              id: "demo-u-gerant",
              boutiqueId: BOUTIQUE_DEMO_ID,
              nom: "Awa (Démo)",
              role: Role.gerant,
              creeLe: utc,
            ),
          );
      await _base.into(_base.utilisateurs).insert(
            UtilisateursCompanion.insert(
              id: "demo-u-vendeur",
              boutiqueId: BOUTIQUE_DEMO_ID,
              nom: "Moussa (Démo)",
              role: Role.vendeur,
              creeLe: utc,
            ),
          );

      final articles = [
        ("demo-p-riz", "demo-d-riz", "Riz parfumé", UniteDeBase.gramme, 600, 800, 50000),
        ("demo-p-huile", "demo-d-huile", "Huile", UniteDeBase.millilitre, 1100, 1400, 20000),
        ("demo-p-sucre", "demo-d-sucre", "Sucre", UniteDeBase.gramme, 650, 850, 30000),
        ("demo-p-lait", "demo-d-lait", "Lait en poudre", UniteDeBase.piece, 2200, 2800, 25),
      ];
      for (var i = 0; i < articles.length; i++) {
        final a = articles[i];
        final lotId = "demo-lot-$i";
        await _base.into(_base.produits).insert(
              ProduitsCompanion.insert(
                id: a.$1,
                boutiqueId: BOUTIQUE_DEMO_ID,
                nom: a.$3,
                uniteDeBase: a.$4,
                creeLe: utc.subtract(Duration(days: 10 - i)),
                modifieLe: utc,
              ),
            );
        await _base.into(_base.declinaisons).insert(
              DeclinaisonsCompanion.insert(
                id: a.$2,
                produitId: a.$1,
                libelle: "Standard",
                prixDeVente: a.$6,
                creeLe: utc,
                modifieLe: utc,
              ),
            );
        await _base.into(_base.lots).insert(
              LotsCompanion.insert(
                id: lotId,
                declinaisonId: a.$2,
                numeroDeLot: "L-DEMO-0${i + 1}",
                dateDeReception: utc.subtract(const Duration(days: 7)),
              ),
            );
        await _base.into(_base.coutsLots).insert(
              CoutsLotsCompanion.insert(lotId: lotId, coutUnitaire: a.$5),
            );
        await _base.into(_base.mouvementsDeStock).insert(
              MouvementsDeStockCompanion.insert(
                id: "demo-m-init-$i",
                boutiqueId: BOUTIQUE_DEMO_ID,
                emplacementId: EMPLACEMENT_DEMO_ID,
                declinaisonId: a.$2,
                lotId: const Value.absent(),
                typeDeMouvement: TypeDeMouvement.reception,
                variation: a.$7,
                horodatage: utc.subtract(const Duration(days: 7)),
                utilisateurId: "demo-u-gerant",
                operationId: "demo-op-init-$i",
              ),
            );
      }

      // ventes reparties sur 7 jours
      final totaux = [18000, 24000, 15000, 31000, 22000, 28000, 35000];
      for (var jour = 0; jour < totaux.length; jour++) {
        var vendeur = "demo-u-vendeur";
        if (jour % 2 == 0) {
          vendeur = "demo-u-gerant";
        }
        await _base.into(_base.ventes).insert(
              VentesCompanion.insert(
                id: "demo-v-$jour",
                boutiqueId: BOUTIQUE_DEMO_ID,
                emplacementId: EMPLACEMENT_DEMO_ID,
                utilisateurId: vendeur,
                creeLe: utc.subtract(Duration(days: 6 - jour)),
                sousTotal: totaux[jour],
                remiseMontant: 0,
                total: totaux[jour],
                modeDePaiement: ModeDePaiement.especes,
                statut: StatutDeVente.validee,
              ),
            );
      }

      // quelques pertes pour les courbes
      await _base.into(_base.mouvementsDeStock).insert(
            MouvementsDeStockCompanion.insert(
              id: "demo-perte-1",
              boutiqueId: BOUTIQUE_DEMO_ID,
              emplacementId: EMPLACEMENT_DEMO_ID,
              declinaisonId: "demo-d-lait",
              typeDeMouvement: TypeDeMouvement.perte,
              variation: -2,
              horodatage: utc.subtract(const Duration(days: 2)),
              utilisateurId: "demo-u-gerant",
              operationId: "demo-op-perte-1",
            ),
          );
      await _base.into(_base.mouvementsDeStock).insert(
            MouvementsDeStockCompanion.insert(
              id: "demo-perte-2",
              boutiqueId: BOUTIQUE_DEMO_ID,
              emplacementId: EMPLACEMENT_DEMO_ID,
              declinaisonId: "demo-d-huile",
              typeDeMouvement: TypeDeMouvement.casse,
              variation: -1000,
              horodatage: utc.subtract(const Duration(days: 1)),
              utilisateurId: "demo-u-vendeur",
              operationId: "demo-op-perte-2",
            ),
          );
    });
  }

  Future<void> effacer() async {
    await _base.transaction(() async {
      final produits = await (_base.select(_base.produits)
            ..where((t) => t.boutiqueId.equals(BOUTIQUE_DEMO_ID)))
          .get();
      final idsProduits = [for (final p in produits) p.id];
      var declinaisons = const <LigneDeclinaison>[];
      if (idsProduits.isNotEmpty) {
        declinaisons = await (_base.select(_base.declinaisons)
              ..where((t) => t.produitId.isIn(idsProduits)))
            .get();
      }
      final idsDeclinaisons = [for (final d in declinaisons) d.id];
      var lots = const <LigneLot>[];
      if (idsDeclinaisons.isNotEmpty) {
        lots = await (_base.select(_base.lots)
              ..where((t) => t.declinaisonId.isIn(idsDeclinaisons)))
            .get();
      }
      final idsLots = [for (final l in lots) l.id];
      final ventes = await (_base.select(_base.ventes)
            ..where((t) => t.boutiqueId.equals(BOUTIQUE_DEMO_ID)))
          .get();
      final idsVentes = [for (final v in ventes) v.id];

      if (idsVentes.isNotEmpty) {
        await (_base.delete(_base.lignesDeVente)..where((t) => t.venteId.isIn(idsVentes))).go();
      }
      await (_base.delete(_base.ventes)..where((t) => t.boutiqueId.equals(BOUTIQUE_DEMO_ID))).go();
      await (_base.delete(_base.mouvementsDeStock)
            ..where((t) => t.boutiqueId.equals(BOUTIQUE_DEMO_ID)))
          .go();
      if (idsLots.isNotEmpty) {
        await (_base.delete(_base.coutsLots)..where((t) => t.lotId.isIn(idsLots))).go();
        await (_base.delete(_base.lots)..where((t) => t.id.isIn(idsLots))).go();
      }
      if (idsDeclinaisons.isNotEmpty) {
        await (_base.delete(_base.historiquePrix)
              ..where((t) => t.declinaisonId.isIn(idsDeclinaisons)))
            .go();
        await (_base.delete(_base.conditionnements)
              ..where((t) => t.declinaisonId.isIn(idsDeclinaisons)))
            .go();
        await (_base.delete(_base.reglagesDeVente)
              ..where((t) => t.declinaisonId.isIn(idsDeclinaisons)))
            .go();
        await (_base.delete(_base.declinaisons)..where((t) => t.id.isIn(idsDeclinaisons))).go();
      }
      await (_base.delete(_base.produits)..where((t) => t.boutiqueId.equals(BOUTIQUE_DEMO_ID))).go();
      await (_base.delete(_base.utilisateurs)..where((t) => t.boutiqueId.equals(BOUTIQUE_DEMO_ID)))
          .go();
      await (_base.delete(_base.emplacements)..where((t) => t.boutiqueId.equals(BOUTIQUE_DEMO_ID)))
          .go();
      await (_base.delete(_base.boutiques)..where((t) => t.id.equals(BOUTIQUE_DEMO_ID))).go();
    });
  }
}

class LecteurDeCourbes {
  LecteurDeCourbes(this._base);

  final BaseLocale _base;

  Future<DonneesDeCourbes> lire({
    required String boutiqueId,
    required Role role,
    String? utilisateurId,
    DateTime? depuis,
  }) async {
    final voitLesVentes = PolitiqueDePermissions.autorise(role, Permission.vendre);
    final voitLesPertes = PolitiqueDePermissions.autorise(role, Permission.declarerPerte);
    final parJour = <String, int>{};
    final parVendeur = <String, int>{};

    if (voitLesVentes) {
      final ventes = await (_base.select(_base.ventes)
            ..where(
              (t) =>
                  t.boutiqueId.equals(boutiqueId) &
                  t.statut.equalsValue(StatutDeVente.validee),
            ))
          .get();
      final utilisateurs = await (_base.select(_base.utilisateurs)
            ..where((t) => t.boutiqueId.equals(boutiqueId)))
          .get();
      final nomsUtilisateurs = {for (final u in utilisateurs) u.id: u.nom};

      final ventesTriees = List<LigneVente>.from(ventes)
        ..sort((a, b) => a.creeLe.compareTo(b.creeLe));
      for (final v in ventesTriees) {
        if (depuis != null && v.creeLe.toUtc().isBefore(depuis.toUtc())) {
          continue;
        }
        // un vendeur ne voit que ses propres ventes dans les courbes
        if (role == Role.vendeur && utilisateurId != null && v.utilisateurId != utilisateurId) {
          continue;
        }
        final d = v.creeLe.toLocal();
        final cleJour = "${d.day.toString().padLeft(2, "0")}/${d.month.toString().padLeft(2, "0")}";
        final montant = v.montantRecu ?? v.total;
        parJour[cleJour] = (parJour[cleJour] ?? 0) + montant;
        final nom = nomsUtilisateurs[v.utilisateurId] ?? "Autre";
        parVendeur[nom] = (parVendeur[nom] ?? 0) + montant;
      }
    }

    final parPerte = <String, int>{};
    if (voitLesPertes) {
      final mouvements = await (_base.select(_base.mouvementsDeStock)
            ..where((t) => t.boutiqueId.equals(boutiqueId)))
          .get();
      for (final m in mouvements) {
        if (depuis != null && m.horodatage.toUtc().isBefore(depuis.toUtc())) {
          continue;
        }
        if (m.typeDeMouvement == TypeDeMouvement.perte) {
          parPerte["Perte"] = (parPerte["Perte"] ?? 0) + m.variation.abs();
        } else if (m.typeDeMouvement == TypeDeMouvement.casse) {
          parPerte["Casse"] = (parPerte["Casse"] ?? 0) + m.variation.abs();
        } else if (m.typeDeMouvement == TypeDeMouvement.don) {
          parPerte["Don"] = (parPerte["Don"] ?? 0) + m.variation.abs();
        }
      }
    }

    // prix d'achat strictement masque au vendeur
    final prix = <ComparaisonDePrix>[];
    if (PolitiqueDePermissions.autorise(role, Permission.voirPrixAchat)) {
      final produits = await (_base.select(_base.produits)
            ..where((t) => t.boutiqueId.equals(boutiqueId)))
          .get();
      final nomsProduits = {for (final p in produits) p.id: p.nom};
      final declinaisons = await _base.select(_base.declinaisons).get();
      final lots = await _base.select(_base.lots).get();
      final couts = await _base.select(_base.coutsLots).get();
      final coutParLot = {for (final c in couts) c.lotId: c.coutUnitaire};

      for (final d in declinaisons) {
        final nom = nomsProduits[d.produitId];
        if (nom == null) {
          continue;
        }
        var coutMoyen = 0;
        var count = 0;
        for (final lot in lots) {
          if (lot.declinaisonId == d.id) {
            final c = coutParLot[lot.id];
            if (c != null) {
              coutMoyen += c;
              count += 1;
            }
          }
        }
        if (count > 0) {
          prix.add(
            ComparaisonDePrix(
              produit: nom,
              prixAchat: coutMoyen ~/ count,
              prixVente: d.prixDeVente,
            ),
          );
        }
      }
    }

    return DonneesDeCourbes(
      ventesParJour: [
        for (final e in parJour.entries) PointDeCourbe(libelle: e.key, valeur: e.value),
      ],
      prixAchatVente: prix,
      pertesParMotif: [
        for (final e in parPerte.entries) PointDeCourbe(libelle: e.key, valeur: e.value),
      ],
      ventesParVendeur: [
        for (final e in parVendeur.entries) PointDeCourbe(libelle: e.key, valeur: e.value),
      ],
    );
  }
}
