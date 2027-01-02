import "package:drift/drift.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/credit/domaine/entites/client_credit.dart";
import "package:go_mystock/fonctionnalites/synchronisation/donnees/sauvegarde_et_restauration_firestore.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/mode_de_paiement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/securite/role.dart";

// convertit la base locale Drift vers/depuis SauvegardeBoutique
// regle stricte : un vendeur n'extrait ni ne restaure jamais coutsLots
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

    final ventes = await (_base.select(_base.ventes)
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

    return SauvegardeBoutique(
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
            "modeDePaiement": v.modeDePaiement.name,
            "clientNom": v.clientNom,
            "statut": v.statut.name,
            "derogationMotif": v.derogationMotif,
            "remiseApprouveePar": v.remiseApprouveePar,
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
    );
  }

  Future<void> appliquer({
    required String boutiqueId,
    required Role role,
    required SauvegardeBoutique donnees,
  }) async {
    await _base.transaction(() async {
      for (final doc in donnees.produits) {
        final id = _texte(doc, "id");
        final bId = _texte(doc, "boutiqueId");
        final nom = _texte(doc, "nom");
        final creeLe = _date(doc, "creeLe");
        if (id == null || bId != boutiqueId || nom == null || creeLe == null) {
          continue;
        }
        final unite = _enumParNom(UniteDeBase.values, _texte(doc, "uniteDeBase")) ??
            UniteDeBase.piece;
        await _base.into(_base.produits).insertOnConflictUpdate(
              ProduitsCompanion.insert(
                id: id,
                boutiqueId: boutiqueId,
                nom: nom,
                categorie: Value(_texte(doc, "categorie")),
                uniteDeBase: unite,
                estArchive: Value(_booleen(doc, "estArchive") ?? false),
                creePar: Value(_texte(doc, "creePar")),
                creeLe: creeLe,
                modifieLe: _date(doc, "modifieLe") ?? creeLe,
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
                modifieLe: _date(doc, "modifieLe") ?? creeLe,
              ),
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
        await _base.into(_base.lots).insertOnConflictUpdate(
              LotsCompanion.insert(
                id: id,
                declinaisonId: declinaisonId,
                numeroDeLot: numero,
                datePeremption: Value(_texte(doc, "datePeremption")),
                dateDeReception: dateReception,
              ),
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
          await _base.into(_base.coutsLots).insertOnConflictUpdate(
                CoutsLotsCompanion.insert(lotId: lotId, coutUnitaire: cout),
              );
        }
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
        final mode = _enumParNom(ModeDePaiement.values, _texte(doc, "modeDePaiement")) ??
            ModeDePaiement.especes;
        final statut =
            _enumParNom(StatutDeVente.values, _texte(doc, "statut")) ?? StatutDeVente.validee;
        await _base.into(_base.ventes).insertOnConflictUpdate(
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
                modeDePaiement: mode,
                clientNom: Value(_texte(doc, "clientNom")),
                statut: statut,
                derogationMotif: Value(_texte(doc, "derogationMotif")),
                remiseApprouveePar: Value(_texte(doc, "remiseApprouveePar")),
              ),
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
        await _base.into(_base.clients).insertOnConflictUpdate(
              ClientsCompanion.insert(
                id: id,
                boutiqueId: boutiqueId,
                nom: nom,
                telephone: telephone,
                plafondCredit: Value(_entier(doc, "plafondCredit") ?? 0),
                creeLe: creeLe,
              ),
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
        await _base.into(_base.dettes).insertOnConflictUpdate(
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
        await _base.into(_base.paiementsDette).insertOnConflictUpdate(
              PaiementsDetteCompanion.insert(
                id: id,
                detteId: detteId,
                montant: montant,
                modeDePaiement: mode,
                utilisateurId: utilisateurId,
                creeLe: creeLe,
              ),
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
