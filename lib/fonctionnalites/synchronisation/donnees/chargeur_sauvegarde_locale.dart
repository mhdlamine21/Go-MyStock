import "package:drift/drift.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/credit/domaine/entites/client_credit.dart";
import "package:go_mystock/fonctionnalites/inventaire/domaine/entites/inventaire_programme.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/operation_en_attente.dart";
import "package:go_mystock/fonctionnalites/synchronisation/donnees/sauvegarde_et_restauration_firestore.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/mode_de_paiement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/securite/role.dart";

// convertit toute la base locale Drift vers/depuis SauvegardeBoutique
// regles strictes :
// - aucun code PIN, sel, empreinte, biometrie ni photo locale n'est jamais sauvegarde
// - un vendeur n'extrait ni ne restaure jamais coutsLots
// - une donnee locale plus recente ou en attente d'envoi n'est jamais ecrasee
class ChargeurSauvegardeLocale {
  ChargeurSauvegardeLocale(this._base);

  final BaseLocale _base;

  Future<bool> boutiqueEstVide(String boutiqueId) async {
    final produits = await (_base.select(_base.produits)
          ..where((table) => table.boutiqueId.equals(boutiqueId))
          ..limit(1))
        .get();
    return produits.isEmpty;
  }

  Future<SauvegardeBoutique> extraire({
    required String boutiqueId,
    required Role role,
  }) async {
    final boutiques = await (_base.select(_base.boutiques)
          ..where((table) => table.id.equals(boutiqueId)))
        .get();
    final emplacements = await (_base.select(_base.emplacements)
          ..where((table) => table.boutiqueId.equals(boutiqueId)))
        .get();
    final reglages = await (_base.select(_base.reglagesDeBoutique)
          ..where((table) => table.boutiqueId.equals(boutiqueId)))
        .get();
    final utilisateurs = await (_base.select(_base.utilisateurs)
          ..where((table) => table.boutiqueId.equals(boutiqueId)))
        .get();

    final produits = await (_base.select(_base.produits)
          ..where((table) => table.boutiqueId.equals(boutiqueId)))
        .get();
    final idsProduits = {for (final p in produits) p.id};

    final toutesDeclinaisons = await _base.select(_base.declinaisons).get();
    final declinaisons = [
      for (final d in toutesDeclinaisons)
        if (idsProduits.contains(d.produitId)) d,
    ];
    final idsDeclinaisons = {for (final d in declinaisons) d.id};

    final tousReglagesVente = await _base.select(_base.reglagesDeVente).get();
    final reglagesVente = [
      for (final r in tousReglagesVente)
        if (idsDeclinaisons.contains(r.declinaisonId)) r,
    ];

    final tousConds = await _base.select(_base.conditionnements).get();
    final conditionnements = [
      for (final c in tousConds)
        if (idsDeclinaisons.contains(c.declinaisonId)) c,
    ];

    final toutHisto = await _base.select(_base.historiquePrix).get();
    final historiquePrix = [
      for (final h in toutHisto)
        if (idsDeclinaisons.contains(h.declinaisonId)) h,
    ];

    final tousLots = await _base.select(_base.lots).get();
    final lots = [
      for (final l in tousLots)
        if (idsDeclinaisons.contains(l.declinaisonId)) l,
    ];
    final idsLots = {for (final l in lots) l.id};

    var coutsLots = const <Map<String, Object?>>[];
    if (role != Role.vendeur) {
      final tousCouts = await _base.select(_base.coutsLots).get();
      coutsLots = [
        for (final c in tousCouts)
          if (idsLots.contains(c.lotId))
            {
              "id": c.lotId,
              "lotId": c.lotId,
              "coutUnitaire": c.coutUnitaire,
            },
      ];
    }

    final mouvements = await (_base.select(_base.mouvementsDeStock)
          ..where((table) => table.boutiqueId.equals(boutiqueId)))
        .get();

    final ventes = await (_base.select(_base.ventes)
          ..where((table) => table.boutiqueId.equals(boutiqueId)))
        .get();
    final idsVentes = {for (final v in ventes) v.id};

    final toutesLignesVente = await _base.select(_base.lignesDeVente).get();
    final lignesDeVente = [
      for (final lv in toutesLignesVente)
        if (idsVentes.contains(lv.venteId)) lv,
    ];

    final clotures = await (_base.select(_base.clotures)
          ..where((table) => table.boutiqueId.equals(boutiqueId)))
        .get();

    final clients = await (_base.select(_base.clients)
          ..where((table) => table.boutiqueId.equals(boutiqueId)))
        .get();

    final dettes = await (_base.select(_base.dettes)
          ..where((table) => table.boutiqueId.equals(boutiqueId)))
        .get();
    final idsDettes = {for (final d in dettes) d.id};

    final tousPaiements = await _base.select(_base.paiementsDette).get();
    final paiements = [
      for (final p in tousPaiements)
        if (idsDettes.contains(p.detteId)) p,
    ];

    final plannings = await (_base.select(_base.planningsDInventaire)
          ..where((table) => table.boutiqueId.equals(boutiqueId)))
        .get();
    final sessions = await (_base.select(_base.sessionsDInventaire)
          ..where((table) => table.boutiqueId.equals(boutiqueId)))
        .get();
    final idsSessions = {for (final s in sessions) s.id};

    final toutesLignesInv = await _base.select(_base.lignesDInventaire).get();
    final lignesInv = [
      for (final li in toutesLignesInv)
        if (idsSessions.contains(li.sessionId)) li,
    ];

    return SauvegardeBoutique(
      boutiques: [
        for (final b in boutiques)
          {
            "id": b.id,
            "nom": b.nom,
            "creeLe": b.creeLe.toUtc().toIso8601String(),
          },
      ],
      emplacements: [
        for (final e in emplacements)
          {
            "id": e.id,
            "boutiqueId": e.boutiqueId,
            "nom": e.nom,
          },
      ],
      reglages: [
        for (final r in reglages)
          {
            "id": r.boutiqueId,
            "boutiqueId": r.boutiqueId,
            "delaiDInactiviteEnMinutes": r.delaiDInactiviteEnMinutes,
            "remplirPrixAutomatiquement": r.remplirPrixAutomatiquement,
            "plafondCreditParDefaut": r.plafondCreditParDefaut,
            "notificationsActivees": r.notificationsActivees,
            "derniereNotificationJour": r.derniereNotificationJour,
            "modifieLe": r.modifieLe.toUtc().toIso8601String(),
          },
      ],
      utilisateurs: [
        for (final u in utilisateurs)
          {
            "id": u.id,
            "boutiqueId": u.boutiqueId,
            "nom": u.nom,
            "role": u.role.name,
            "estActif": u.estActif,
            "creeLe": u.creeLe.toUtc().toIso8601String(),
            "modifieLe": u.modifieLe.toUtc().toIso8601String(),
          },
      ],
      produits: [
        for (final p in produits)
          {
            "id": p.id,
            "boutiqueId": p.boutiqueId,
            "nom": p.nom,
            "categorie": p.categorie,
            "uniteDeBase": p.uniteDeBase.name,
            "estArchive": p.estArchive,
            "creePar": p.creePar,
            "creeLe": p.creeLe.toUtc().toIso8601String(),
            "modifieLe": p.modifieLe.toUtc().toIso8601String(),
          },
      ],
      declinaisons: [
        for (final d in declinaisons)
          {
            "id": d.id,
            "produitId": d.produitId,
            "libelle": d.libelle,
            "codeBarres": d.codeBarres,
            "prixDeVente": d.prixDeVente,
            "prixMinimum": d.prixMinimum,
            "seuilDAlerte": d.seuilDAlerte,
            "estParDefaut": d.estParDefaut,
            "estArchive": d.estArchive,
            "creeLe": d.creeLe.toUtc().toIso8601String(),
            "modifieLe": d.modifieLe.toUtc().toIso8601String(),
          },
      ],
      reglagesVente: [
        for (final r in reglagesVente)
          {
            "id": r.declinaisonId,
            "declinaisonId": r.declinaisonId,
            "unites": r.unites,
            "unitePrix": r.unitePrix,
            "aDateExpiration": r.aDateExpiration,
          },
      ],
      conditionnements: [
        for (final c in conditionnements)
          {
            "id": c.id,
            "declinaisonId": c.declinaisonId,
            "nom": c.nom,
            "quantiteEnBase": c.quantiteEnBase,
            "prixDeVente": c.prixDeVente,
          },
      ],
      historiquePrix: [
        for (final h in historiquePrix)
          {
            "id": h.id,
            "declinaisonId": h.declinaisonId,
            "ancienPrix": h.ancienPrix,
            "nouveauPrix": h.nouveauPrix,
            "modifiePar": h.modifiePar,
            "modifieLe": h.modifieLe.toUtc().toIso8601String(),
          },
      ],
      lots: [
        for (final l in lots)
          {
            "id": l.id,
            "declinaisonId": l.declinaisonId,
            "numeroDeLot": l.numeroDeLot,
            "datePeremption": l.datePeremption,
            "dateDeReception": l.dateDeReception.toUtc().toIso8601String(),
          },
      ],
      coutsLots: coutsLots,
      mouvements: [
        for (final m in mouvements)
          {
            "id": m.id,
            "boutiqueId": m.boutiqueId,
            "emplacementId": m.emplacementId,
            "declinaisonId": m.declinaisonId,
            "lotId": m.lotId,
            "typeDeMouvement": m.typeDeMouvement.name,
            "variation": m.variation,
            "horodatage": m.horodatage.toUtc().toIso8601String(),
            "utilisateurId": m.utilisateurId,
            "operationId": m.operationId,
            "motif": m.motif,
          },
      ],
      ventes: [
        for (final v in ventes)
          {
            "id": v.id,
            "boutiqueId": v.boutiqueId,
            "emplacementId": v.emplacementId,
            "utilisateurId": v.utilisateurId,
            "creeLe": v.creeLe.toUtc().toIso8601String(),
            "sousTotal": v.sousTotal,
            "remiseMontant": v.remiseMontant,
            "remisePourcentage": v.remisePourcentage,
            "total": v.total,
            "montantRecu": v.montantRecu,
            "modeDePaiement": v.modeDePaiement.name,
            "clientNom": v.clientNom,
            "statut": v.statut.name,
            "derogationMotif": v.derogationMotif,
            "remiseApprouveePar": v.remiseApprouveePar,
          },
      ],
      lignesDeVente: [
        for (final lv in lignesDeVente)
          {
            "id": lv.id,
            "venteId": lv.venteId,
            "declinaisonId": lv.declinaisonId,
            "libelle": lv.libelle,
            "quantite": lv.quantite,
            "prixUnitaire": lv.prixUnitaire,
            "prixSouhaite": lv.prixSouhaite,
            "diviseurDePrix": lv.diviseurDePrix,
            "totalLigne": lv.totalLigne,
            "montantPaye": lv.montantPaye,
          },
      ],
      clotures: [
        for (final c in clotures)
          {
            "id": c.id,
            "boutiqueId": c.boutiqueId,
            "emplacementId": c.emplacementId,
            "utilisateurId": c.utilisateurId,
            "jour": c.jour,
            "nombreDeVentes": c.nombreDeVentes,
            "totalDesVentes": c.totalDesVentes,
            "fondDeCaisse": c.fondDeCaisse,
            "especesAttendues": c.especesAttendues,
            "especesComptees": c.especesComptees,
            "creeLe": c.creeLe.toUtc().toIso8601String(),
            "note": c.note,
          },
      ],
      clients: [
        for (final c in clients)
          {
            "id": c.id,
            "boutiqueId": c.boutiqueId,
            "nom": c.nom,
            "telephone": c.telephone,
            "plafondCredit": c.plafondCredit,
            "creeLe": c.creeLe.toUtc().toIso8601String(),
          },
      ],
      dettes: [
        for (final d in dettes)
          {
            "id": d.id,
            "boutiqueId": d.boutiqueId,
            "clientId": d.clientId,
            "venteId": d.venteId,
            "montantInitial": d.montantInitial,
            "echeance": d.echeance?.toUtc().toIso8601String(),
            "statut": d.statut.name,
            "motifAnnulation": d.motifAnnulation,
            "annuleePar": d.annuleePar,
            "creeLe": d.creeLe.toUtc().toIso8601String(),
          },
      ],
      paiementsDette: [
        for (final p in paiements)
          {
            "id": p.id,
            "detteId": p.detteId,
            "montant": p.montant,
            "modeDePaiement": p.modeDePaiement.name,
            "utilisateurId": p.utilisateurId,
            "creeLe": p.creeLe.toUtc().toIso8601String(),
          },
      ],
      planningsInventaire: [
        for (final p in plannings)
          {
            "id": p.id,
            "boutiqueId": p.boutiqueId,
            "titre": p.titre,
            "frequence": p.frequence.name,
            "assigneA": p.assigneA,
            "prochaineEcheance": p.prochaineEcheance.toUtc().toIso8601String(),
            "actif": p.actif,
            "creePar": p.creePar,
            "creeLe": p.creeLe.toUtc().toIso8601String(),
          },
      ],
      sessionsInventaire: [
        for (final s in sessions)
          {
            "id": s.id,
            "boutiqueId": s.boutiqueId,
            "planningId": s.planningId,
            "utilisateurId": s.utilisateurId,
            "creeLe": s.creeLe.toUtc().toIso8601String(),
            "valideLe": s.valideLe?.toUtc().toIso8601String(),
            "validePar": s.validePar,
            "statut": s.statut.name,
          },
      ],
      lignesInventaire: [
        for (final li in lignesInv)
          {
            "id": li.id,
            "sessionId": li.sessionId,
            "declinaisonId": li.declinaisonId,
            "lotId": li.lotId,
            "attendu": li.attendu,
            "trouve": li.trouve,
            "conforme": li.conforme,
          },
      ],
    );
  }

  Future<void> appliquer({
    required String boutiqueId,
    required Role role,
    required SauvegardeBoutique donnees,
  }) async {
    await _base.transaction(() async {
      // operations locales non encore envoyees : on ne doit jamais ecraser leur resultat
      final opsEnAttente = await (_base.select(_base.operationsEnAttente)
            ..where((table) => table.statut.equalsValue(StatutOperation.envoyee).not()))
          .get();
      final idsOpsEnAttente = {for (final op in opsEnAttente) op.id};

      for (final doc in donnees.boutiques) {
        final id = _texte(doc, "id");
        final nom = _texte(doc, "nom");
        final creeLe = _date(doc, "creeLe");
        if (id != boutiqueId || nom == null || creeLe == null) {
          continue;
        }
        await _base.into(_base.boutiques).insertOnConflictUpdate(
              BoutiquesCompanion.insert(
                id: id!,
                nom: nom,
                creeLe: creeLe,
              ),
            );
      }

      for (final doc in donnees.emplacements) {
        final id = _texte(doc, "id");
        final bId = _texte(doc, "boutiqueId");
        final nom = _texte(doc, "nom");
        if (id == null || bId != boutiqueId || nom == null) {
          continue;
        }
        await _base.into(_base.emplacements).insertOnConflictUpdate(
              EmplacementsCompanion.insert(
                id: id,
                boutiqueId: boutiqueId,
                nom: nom,
              ),
            );
      }

      for (final doc in donnees.reglages) {
        final bId = _texte(doc, "boutiqueId") ?? _texte(doc, "id");
        final delai = _entier(doc, "delaiDInactiviteEnMinutes");
        final modifieLe = _date(doc, "modifieLe");
        if (bId != boutiqueId || delai == null || modifieLe == null) {
          continue;
        }
        final local = await (_base.select(_base.reglagesDeBoutique)
              ..where((t) => t.boutiqueId.equals(boutiqueId)))
            .getSingleOrNull();
        if (local != null && local.modifieLe.toUtc().isAfter(modifieLe)) {
          continue;
        }
        await _base.into(_base.reglagesDeBoutique).insertOnConflictUpdate(
              ReglagesDeBoutiqueCompanion.insert(
                boutiqueId: boutiqueId,
                delaiDInactiviteEnMinutes: delai,
                remplirPrixAutomatiquement: Value(_booleen(doc, "remplirPrixAutomatiquement") ?? true),
                plafondCreditParDefaut: Value(_entier(doc, "plafondCreditParDefaut") ?? 0),
                notificationsActivees: Value(_booleen(doc, "notificationsActivees") ?? true),
                derniereNotificationJour: Value(_texte(doc, "derniereNotificationJour")),
                modifieLe: modifieLe,
              ),
            );
      }

      for (final doc in donnees.utilisateurs) {
        final id = _texte(doc, "id");
        final bId = _texte(doc, "boutiqueId");
        final nom = _texte(doc, "nom");
        final roleU = _enumParNom(Role.values, _texte(doc, "role"));
        final creeLe = _date(doc, "creeLe");
        if (id == null || bId != boutiqueId || nom == null || roleU == null || creeLe == null) {
          continue;
        }
        final modifieLe = _date(doc, "modifieLe") ?? creeLe;
        final local = await (_base.select(_base.utilisateurs)
              ..where((t) => t.id.equals(id)))
            .getSingleOrNull();
        if (local != null && local.modifieLe.toUtc().isAfter(modifieLe)) {
          continue;
        }
        await _base.into(_base.utilisateurs).insertOnConflictUpdate(
              UtilisateursCompanion.insert(
                id: id,
                boutiqueId: boutiqueId,
                nom: nom,
                role: roleU,
                estActif: Value(_booleen(doc, "estActif") ?? true),
                creeLe: creeLe,
                modifieLe: Value(modifieLe),
              ),
            );
      }

      for (final doc in donnees.produits) {
        final id = _texte(doc, "id");
        final bId = _texte(doc, "boutiqueId");
        final nom = _texte(doc, "nom");
        final creeLe = _date(doc, "creeLe");
        if (id == null || bId != boutiqueId || nom == null || creeLe == null) {
          continue;
        }
        final modifieLe = _date(doc, "modifieLe") ?? creeLe;
        final local = await (_base.select(_base.produits)..where((t) => t.id.equals(id)))
            .getSingleOrNull();
        if (local != null && local.modifieLe.toUtc().isAfter(modifieLe)) {
          continue;
        }
        final unite = _enumParNom(UniteDeBase.values, _texte(doc, "uniteDeBase")) ??
            UniteDeBase.piece;
        // conserve le chemin de la photo locale existante (jamais ecrase par la sauvegarde cloud)
        final photoLocale = local?.cheminPhoto;
        await _base.into(_base.produits).insertOnConflictUpdate(
              ProduitsCompanion.insert(
                id: id,
                boutiqueId: boutiqueId,
                nom: nom,
                categorie: Value(_texte(doc, "categorie")),
                uniteDeBase: unite,
                estArchive: Value(_booleen(doc, "estArchive") ?? false),
                creePar: Value(_texte(doc, "creePar")),
                cheminPhoto: Value(photoLocale),
                creeLe: creeLe,
                modifieLe: modifieLe,
              ),
            );
      }

      for (final doc in donnees.declinaisons) {
        final id = _texte(doc, "id");
        final produitId = _texte(doc, "produitId");
        final libelle = _texte(doc, "libelle");
        final prix = _entier(doc, "prixDeVente");
        final creeLe = _date(doc, "creeLe");
        if (id == null || produitId == null || libelle == null || prix == null || creeLe == null) {
          continue;
        }
        final modifieLe = _date(doc, "modifieLe") ?? creeLe;
        final local = await (_base.select(_base.declinaisons)..where((t) => t.id.equals(id)))
            .getSingleOrNull();
        if (local != null && local.modifieLe.toUtc().isAfter(modifieLe)) {
          continue;
        }
        await _base.into(_base.declinaisons).insertOnConflictUpdate(
              DeclinaisonsCompanion.insert(
                id: id,
                produitId: produitId,
                libelle: libelle,
                codeBarres: Value(_texte(doc, "codeBarres")),
                prixDeVente: prix,
                prixMinimum: Value(_entier(doc, "prixMinimum")),
                seuilDAlerte: Value(_entier(doc, "seuilDAlerte")),
                estParDefaut: Value(_booleen(doc, "estParDefaut") ?? false),
                estArchive: Value(_booleen(doc, "estArchive") ?? false),
                creeLe: creeLe,
                modifieLe: modifieLe,
              ),
            );
      }

      for (final doc in donnees.reglagesVente) {
        final declinaisonId = _texte(doc, "declinaisonId") ?? _texte(doc, "id");
        final unites = _texte(doc, "unites");
        final unitePrix = _texte(doc, "unitePrix");
        if (declinaisonId == null || unites == null || unitePrix == null) {
          continue;
        }
        await _base.into(_base.reglagesDeVente).insertOnConflictUpdate(
              ReglagesDeVenteCompanion.insert(
                declinaisonId: declinaisonId,
                unites: unites,
                unitePrix: unitePrix,
                aDateExpiration: Value(_booleen(doc, "aDateExpiration") ?? false),
              ),
            );
      }

      for (final doc in donnees.conditionnements) {
        final id = _texte(doc, "id");
        final declinaisonId = _texte(doc, "declinaisonId");
        final nom = _texte(doc, "nom");
        final qte = _entier(doc, "quantiteEnBase");
        if (id == null || declinaisonId == null || nom == null || qte == null) {
          continue;
        }
        await _base.into(_base.conditionnements).insertOnConflictUpdate(
              ConditionnementsCompanion.insert(
                id: id,
                declinaisonId: declinaisonId,
                nom: nom,
                quantiteEnBase: qte,
                prixDeVente: Value(_entier(doc, "prixDeVente")),
              ),
            );
      }

      for (final doc in donnees.historiquePrix) {
        final id = _texte(doc, "id");
        final declinaisonId = _texte(doc, "declinaisonId");
        final ancien = _entier(doc, "ancienPrix");
        final nouveau = _entier(doc, "nouveauPrix");
        final modifieLe = _date(doc, "modifieLe");
        if (id == null || declinaisonId == null || ancien == null || nouveau == null || modifieLe == null) {
          continue;
        }
        await _base.into(_base.historiquePrix).insert(
              HistoriquePrixCompanion.insert(
                id: id,
                declinaisonId: declinaisonId,
                ancienPrix: ancien,
                nouveauPrix: nouveau,
                modifiePar: Value(_texte(doc, "modifiePar")),
                modifieLe: modifieLe,
              ),
              mode: InsertMode.insertOrIgnore,
            );
      }

      for (final doc in donnees.lots) {
        final id = _texte(doc, "id");
        final declinaisonId = _texte(doc, "declinaisonId");
        final numero = _texte(doc, "numeroDeLot");
        final dateReception = _date(doc, "dateDeReception");
        if (id == null || declinaisonId == null || numero == null || dateReception == null) {
          continue;
        }
        await _base.into(_base.lots).insert(
              LotsCompanion.insert(
                id: id,
                declinaisonId: declinaisonId,
                numeroDeLot: numero,
                datePeremption: Value(_texte(doc, "datePeremption")),
                dateDeReception: dateReception,
              ),
              mode: InsertMode.insertOrIgnore,
            );
      }

      // prix d'achat jamais restaure pour un vendeur
      if (role != Role.vendeur) {
        for (final doc in donnees.coutsLots) {
          final lotId = _texte(doc, "lotId") ?? _texte(doc, "id");
          final cout = _entier(doc, "coutUnitaire");
          if (lotId == null || cout == null) {
            continue;
          }
          await _base.into(_base.coutsLots).insert(
                CoutsLotsCompanion.insert(lotId: lotId, coutUnitaire: cout),
                mode: InsertMode.insertOrIgnore,
              );
        }
      }

      for (final doc in donnees.mouvements) {
        final id = _texte(doc, "id");
        final bId = _texte(doc, "boutiqueId");
        final emplacementId = _texte(doc, "emplacementId");
        final declinaisonId = _texte(doc, "declinaisonId");
        final type = _enumParNom(TypeDeMouvement.values, _texte(doc, "typeDeMouvement"));
        final variation = _entier(doc, "variation");
        final horodatage = _date(doc, "horodatage");
        final utilisateurId = _texte(doc, "utilisateurId");
        final operationId = _texte(doc, "operationId");
        if (id == null ||
            bId != boutiqueId ||
            emplacementId == null ||
            declinaisonId == null ||
            type == null ||
            variation == null ||
            horodatage == null ||
            utilisateurId == null ||
            operationId == null) {
          continue;
        }
        if (idsOpsEnAttente.contains(operationId)) {
          continue;
        }
        await _base.into(_base.mouvementsDeStock).insert(
              MouvementsDeStockCompanion.insert(
                id: id,
                boutiqueId: boutiqueId,
                emplacementId: emplacementId,
                declinaisonId: declinaisonId,
                lotId: Value(_texte(doc, "lotId")),
                typeDeMouvement: type,
                variation: variation,
                horodatage: horodatage,
                utilisateurId: utilisateurId,
                operationId: operationId,
                motif: Value(_texte(doc, "motif")),
              ),
              mode: InsertMode.insertOrIgnore,
            );
      }

      for (final doc in donnees.ventes) {
        final id = _texte(doc, "id");
        final bId = _texte(doc, "boutiqueId");
        final emplacementId = _texte(doc, "emplacementId");
        final utilisateurId = _texte(doc, "utilisateurId");
        final creeLe = _date(doc, "creeLe");
        final sousTotal = _entier(doc, "sousTotal");
        final remiseMontant = _entier(doc, "remiseMontant");
        final total = _entier(doc, "total");
        if (id == null ||
            bId != boutiqueId ||
            emplacementId == null ||
            utilisateurId == null ||
            creeLe == null ||
            sousTotal == null ||
            remiseMontant == null ||
            total == null) {
          continue;
        }
        if (idsOpsEnAttente.contains(id)) {
          continue;
        }
        final mode = _enumParNom(ModeDePaiement.values, _texte(doc, "modeDePaiement")) ??
            ModeDePaiement.especes;
        final statut =
            _enumParNom(StatutDeVente.values, _texte(doc, "statut")) ?? StatutDeVente.validee;
        await _base.into(_base.ventes).insert(
              VentesCompanion.insert(
                id: id,
                boutiqueId: boutiqueId,
                emplacementId: emplacementId,
                utilisateurId: utilisateurId,
                creeLe: creeLe,
                sousTotal: sousTotal,
                remiseMontant: remiseMontant,
                remisePourcentage: Value(_entier(doc, "remisePourcentage")),
                total: total,
                montantRecu: Value(_entier(doc, "montantRecu")),
                modeDePaiement: mode,
                clientNom: Value(_texte(doc, "clientNom")),
                statut: statut,
                derogationMotif: Value(_texte(doc, "derogationMotif")),
                remiseApprouveePar: Value(_texte(doc, "remiseApprouveePar")),
              ),
              mode: InsertMode.insertOrIgnore,
            );
      }

      for (final doc in donnees.lignesDeVente) {
        final id = _texte(doc, "id");
        final venteId = _texte(doc, "venteId");
        final declinaisonId = _texte(doc, "declinaisonId");
        final libelle = _texte(doc, "libelle");
        final quantite = _entier(doc, "quantite");
        final prixUnitaire = _entier(doc, "prixUnitaire");
        final totalLigne = _entier(doc, "totalLigne");
        if (id == null ||
            venteId == null ||
            declinaisonId == null ||
            libelle == null ||
            quantite == null ||
            prixUnitaire == null ||
            totalLigne == null) {
          continue;
        }
        if (idsOpsEnAttente.contains(venteId)) {
          continue;
        }
        await _base.into(_base.lignesDeVente).insert(
              LignesDeVenteCompanion.insert(
                id: id,
                venteId: venteId,
                declinaisonId: declinaisonId,
                libelle: libelle,
                quantite: quantite,
                prixUnitaire: prixUnitaire,
                prixSouhaite: Value(_entier(doc, "prixSouhaite")),
                diviseurDePrix: Value(_entier(doc, "diviseurDePrix") ?? 1),
                totalLigne: totalLigne,
                montantPaye: Value(_entier(doc, "montantPaye")),
              ),
              mode: InsertMode.insertOrIgnore,
            );
      }

      for (final doc in donnees.clotures) {
        final id = _texte(doc, "id");
        final bId = _texte(doc, "boutiqueId");
        final emplacementId = _texte(doc, "emplacementId");
        final utilisateurId = _texte(doc, "utilisateurId");
        final jour = _texte(doc, "jour");
        final nb = _entier(doc, "nombreDeVentes");
        final total = _entier(doc, "totalDesVentes");
        final fond = _entier(doc, "fondDeCaisse");
        final attendues = _entier(doc, "especesAttendues");
        final comptees = _entier(doc, "especesComptees");
        final creeLe = _date(doc, "creeLe");
        if (id == null ||
            bId != boutiqueId ||
            emplacementId == null ||
            utilisateurId == null ||
            jour == null ||
            nb == null ||
            total == null ||
            fond == null ||
            attendues == null ||
            comptees == null ||
            creeLe == null) {
          continue;
        }
        await _base.into(_base.clotures).insert(
              CloturesCompanion.insert(
                id: id,
                boutiqueId: boutiqueId,
                emplacementId: emplacementId,
                utilisateurId: utilisateurId,
                jour: jour,
                nombreDeVentes: nb,
                totalDesVentes: total,
                fondDeCaisse: fond,
                especesAttendues: attendues,
                especesComptees: comptees,
                creeLe: creeLe,
                note: Value(_texte(doc, "note")),
              ),
              mode: InsertMode.insertOrIgnore,
            );
      }

      for (final doc in donnees.clients) {
        final id = _texte(doc, "id");
        final bId = _texte(doc, "boutiqueId");
        final nom = _texte(doc, "nom");
        final telephone = _texte(doc, "telephone");
        final creeLe = _date(doc, "creeLe");
        if (id == null || bId != boutiqueId || nom == null || telephone == null || creeLe == null) {
          continue;
        }
        await _base.into(_base.clients).insert(
              ClientsCompanion.insert(
                id: id,
                boutiqueId: boutiqueId,
                nom: nom,
                telephone: telephone,
                plafondCredit: Value(_entier(doc, "plafondCredit") ?? 0),
                creeLe: creeLe,
              ),
              mode: InsertMode.insertOrIgnore,
            );
      }

      for (final doc in donnees.dettes) {
        final id = _texte(doc, "id");
        final bId = _texte(doc, "boutiqueId");
        final clientId = _texte(doc, "clientId");
        final montant = _entier(doc, "montantInitial");
        final creeLe = _date(doc, "creeLe");
        if (id == null ||
            bId != boutiqueId ||
            clientId == null ||
            montant == null ||
            creeLe == null) {
          continue;
        }
        final statut =
            _enumParNom(StatutDeDette.values, _texte(doc, "statut")) ?? StatutDeDette.enCours;
        await _base.into(_base.dettes).insert(
              DettesCompanion.insert(
                id: id,
                boutiqueId: boutiqueId,
                clientId: clientId,
                venteId: Value(_texte(doc, "venteId")),
                montantInitial: montant,
                echeance: Value(_date(doc, "echeance")),
                statut: statut,
                motifAnnulation: Value(_texte(doc, "motifAnnulation")),
                annuleePar: Value(_texte(doc, "annuleePar")),
                creeLe: creeLe,
              ),
              mode: InsertMode.insertOrIgnore,
            );
      }

      for (final doc in donnees.paiementsDette) {
        final id = _texte(doc, "id");
        final detteId = _texte(doc, "detteId");
        final montant = _entier(doc, "montant");
        final utilisateurId = _texte(doc, "utilisateurId");
        final creeLe = _date(doc, "creeLe");
        if (id == null ||
            detteId == null ||
            montant == null ||
            utilisateurId == null ||
            creeLe == null) {
          continue;
        }
        final mode = _enumParNom(ModeDePaiement.values, _texte(doc, "modeDePaiement")) ??
            ModeDePaiement.especes;
        await _base.into(_base.paiementsDette).insert(
              PaiementsDetteCompanion.insert(
                id: id,
                detteId: detteId,
                montant: montant,
                modeDePaiement: mode,
                utilisateurId: utilisateurId,
                creeLe: creeLe,
              ),
              mode: InsertMode.insertOrIgnore,
            );
      }

      for (final doc in donnees.planningsInventaire) {
        final id = _texte(doc, "id");
        final bId = _texte(doc, "boutiqueId");
        final titre = _texte(doc, "titre");
        final freq = _enumParNom(FrequenceDInventaire.values, _texte(doc, "frequence"));
        final echeance = _date(doc, "prochaineEcheance");
        final creeLe = _date(doc, "creeLe");
        if (id == null || bId != boutiqueId || titre == null || freq == null || echeance == null || creeLe == null) {
          continue;
        }
        await _base.into(_base.planningsDInventaire).insert(
              PlanningsDInventaireCompanion.insert(
                id: id,
                boutiqueId: boutiqueId,
                titre: titre,
                frequence: freq,
                assigneA: Value(_texte(doc, "assigneA")),
                prochaineEcheance: echeance,
                actif: Value(_booleen(doc, "actif") ?? true),
                creePar: Value(_texte(doc, "creePar")),
                creeLe: creeLe,
              ),
              mode: InsertMode.insertOrIgnore,
            );
      }

      for (final doc in donnees.sessionsInventaire) {
        final id = _texte(doc, "id");
        final bId = _texte(doc, "boutiqueId");
        final utilisateurId = _texte(doc, "utilisateurId");
        final creeLe = _date(doc, "creeLe");
        final statut = _enumParNom(StatutDInventaire.values, _texte(doc, "statut"));
        if (id == null || bId != boutiqueId || utilisateurId == null || creeLe == null || statut == null) {
          continue;
        }
        await _base.into(_base.sessionsDInventaire).insert(
              SessionsDInventaireCompanion.insert(
                id: id,
                boutiqueId: boutiqueId,
                planningId: Value(_texte(doc, "planningId")),
                utilisateurId: utilisateurId,
                creeLe: creeLe,
                valideLe: Value(_date(doc, "valideLe")),
                validePar: Value(_texte(doc, "validePar")),
                statut: statut,
              ),
              mode: InsertMode.insertOrIgnore,
            );
      }

      for (final doc in donnees.lignesInventaire) {
        final id = _texte(doc, "id");
        final sessionId = _texte(doc, "sessionId");
        final declinaisonId = _texte(doc, "declinaisonId");
        final lotId = _texte(doc, "lotId");
        final attendu = _entier(doc, "attendu");
        final trouve = _entier(doc, "trouve");
        if (id == null || sessionId == null || declinaisonId == null || lotId == null || attendu == null || trouve == null) {
          continue;
        }
        await _base.into(_base.lignesDInventaire).insert(
              LignesDInventaireCompanion.insert(
                id: id,
                sessionId: sessionId,
                declinaisonId: declinaisonId,
                lotId: lotId,
                attendu: attendu,
                trouve: trouve,
                conforme: Value(_booleen(doc, "conforme") ?? false),
              ),
              mode: InsertMode.insertOrIgnore,
            );
      }
    });
  }

  String? _texte(Map<String, Object?> doc, String cle) {
    final valeur = doc[cle];
    if (valeur is String) {
      return valeur;
    }
    return null;
  }

  int? _entier(Map<String, Object?> doc, String cle) {
    final valeur = doc[cle];
    if (valeur is int) {
      return valeur;
    }
    if (valeur is num) {
      return valeur.toInt();
    }
    return null;
  }

  bool? _booleen(Map<String, Object?> doc, String cle) {
    final valeur = doc[cle];
    if (valeur is bool) {
      return valeur;
    }
    return null;
  }

  DateTime? _date(Map<String, Object?> doc, String cle) {
    final brut = _texte(doc, cle);
    if (brut == null) {
      return null;
    }
    return DateTime.tryParse(brut)?.toUtc();
  }

  T? _enumParNom<T extends Enum>(List<T> valeurs, String? nom) {
    if (nom == null) {
      return null;
    }
    for (final valeur in valeurs) {
      if (valeur.name == nom) {
        return valeur;
      }
    }
    return null;
  }
}
