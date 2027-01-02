import "package:drift/drift.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/inventaire/domaine/cas_d_usage/enregistrer_inventaire.dart";
import "package:go_mystock/fonctionnalites/inventaire/domaine/entites/inventaire.dart";
import "package:go_mystock/fonctionnalites/inventaire/domaine/entites/inventaire_programme.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/erreurs_de_vente.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/identifiants/generateur_d_identifiants.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/quantite.dart";
import "package:go_mystock/noyau/types/resultat.dart";

class LotACompter {
  const LotACompter({
    required this.declinaisonId,
    required this.lotId,
    required this.produit,
    required this.numeroDeLot,
    required this.unite,
    required this.attendu,
  });

  final String declinaisonId;
  final String lotId;
  final String produit;
  final String numeroDeLot;
  final UniteDeBase unite;
  final int attendu;
}

class DepotDInventairesLocal {
  DepotDInventairesLocal(this._base, this._horloge, this._generateur);

  final BaseLocale _base;
  final Horloge _horloge;
  final GenerateurDIdentifiants _generateur;

  // seul le gerant programme une verification
  Future<Resultat<String>> programmer({
    required String boutiqueId,
    required Role role,
    required String titre,
    required FrequenceDInventaire frequence,
    required DateTime prochaineEcheance,
    String? assigneA,
    String? creePar,
  }) async {
    if (role != Role.gerant) {
      return const Echec<String>(
        PermissionRefusee("seul le gerant peut programmer un inventaire"),
      );
    }
    final nom = titre.trim();
    if (nom.isEmpty) {
      return const Echec<String>(
        PermissionRefusee("donnez un titre a la verification"),
      );
    }
    final id = _generateur.suivant();
    await _base.into(_base.planningsDInventaire).insert(
          PlanningsDInventaireCompanion.insert(
            id: id,
            boutiqueId: boutiqueId,
            titre: nom,
            frequence: frequence,
            assigneA: Value(assigneA),
            prochaineEcheance: prochaineEcheance.toUtc(),
            creePar: Value(creePar),
            creeLe: _horloge.maintenant().toUtc(),
          ),
        );
    return Succes<String>(id);
  }

  Future<List<PlanningDInventaire>> listerPlannings({
    required String boutiqueId,
    required Role role,
    required String utilisateurId,
  }) async {
    final noms = await _nomsUtilisateurs(boutiqueId);
    final lignes = await (_base.select(_base.planningsDInventaire)
          ..where((table) => table.boutiqueId.equals(boutiqueId) & table.actif.equals(true))
          ..orderBy([(table) => OrderingTerm.asc(table.prochaineEcheance)]))
        .get();
    final resultat = <PlanningDInventaire>[];
    for (final ligne in lignes) {
      // un vendeur ne voit que l'inventaire qui lui est confie ; le magasinier voit aussi ceux de l'equipe
      if (role == Role.vendeur && ligne.assigneA != utilisateurId) {
        continue;
      }
      if (role == Role.magasinier &&
          ligne.assigneA != null &&
          ligne.assigneA != utilisateurId) {
        continue;
      }
      String? nomAssigne;
      if (ligne.assigneA != null) {
        nomAssigne = noms[ligne.assigneA!];
      }
      resultat.add(
        PlanningDInventaire(
          id: ligne.id,
          titre: ligne.titre,
          frequence: ligne.frequence,
          prochaineEcheance: ligne.prochaineEcheance,
          actif: ligne.actif,
          assigneAId: ligne.assigneA,
          assigneANom: nomAssigne,
        ),
      );
    }
    return resultat;
  }

  Future<List<LotACompter>> lotsACompter(String boutiqueId) async {
    final lignes = await _base
        .customSelect(
          """
          SELECT
            d.id AS declinaison_id,
            l.id AS lot_id,
            p.nom AS produit_nom,
            p.unite_de_base AS unite_de_base,
            l.numero_de_lot AS numero_de_lot,
            COALESCE(SUM(m.variation), 0) AS stock
          FROM lots l
          JOIN declinaisons d ON d.id = l.declinaison_id
          JOIN produits p ON p.id = d.produit_id
          LEFT JOIN mouvements_de_stock m ON m.lot_id = l.id
          WHERE p.boutique_id = ? AND p.est_archive = 0 AND d.est_archive = 0
          GROUP BY l.id
          ORDER BY p.nom, l.numero_de_lot
          """,
          variables: [Variable.withString(boutiqueId)],
          readsFrom: {
            _base.lots,
            _base.declinaisons,
            _base.produits,
            _base.mouvementsDeStock,
          },
        )
        .get();
    return [
      for (final ligne in lignes)
        LotACompter(
          declinaisonId: ligne.read<String>("declinaison_id"),
          lotId: ligne.read<String>("lot_id"),
          produit: ligne.read<String>("produit_nom"),
          numeroDeLot: ligne.read<String>("numero_de_lot"),
          unite: UniteDeBase.values.byName(ligne.read<String>("unite_de_base")),
          attendu: ligne.read<int>("stock"),
        ),
    ];
  }

  // enregistre la verification sans toucher au stock : seul le gerant valide la correction
  Future<String> soumettreComptage({
    required String boutiqueId,
    required String utilisateurId,
    required List<SaisieDeVerification> lignes,
    String? planningId,
  }) async {
    final sessionId = _generateur.suivant();
    final maintenant = _horloge.maintenant().toUtc();
    await _base.transaction(() async {
      await _base.into(_base.sessionsDInventaire).insert(
            SessionsDInventaireCompanion.insert(
              id: sessionId,
              boutiqueId: boutiqueId,
              planningId: Value(planningId),
              utilisateurId: utilisateurId,
              creeLe: maintenant,
              statut: StatutDInventaire.enAttenteValidation,
            ),
          );
      for (final ligne in lignes) {
        await _base.into(_base.lignesDInventaire).insert(
              LignesDInventaireCompanion.insert(
                id: _generateur.suivant(),
                sessionId: sessionId,
                declinaisonId: ligne.declinaisonId,
                lotId: ligne.lotId,
                attendu: ligne.attendu,
                trouve: ligne.trouve,
                conforme: Value(ligne.conforme),
              ),
            );
      }
      if (planningId != null) {
        final planning = await (_base.select(_base.planningsDInventaire)
              ..where((table) => table.id.equals(planningId)))
            .getSingleOrNull();
        if (planning != null) {
          final suivante = prochaineDateSelonFrequence(
            planning.prochaineEcheance,
            planning.frequence,
          );
          await (_base.update(_base.planningsDInventaire)
                ..where((table) => table.id.equals(planningId)))
              .write(PlanningsDInventaireCompanion(prochaineEcheance: Value(suivante)));
        }
      }
    });
    return sessionId;
  }

  // reutilisation directe de EnregistrerInventaire : mouvements signes et immuables
  Future<Resultat<ResumeDInventaire>> validerEtCorriger({
    required String sessionId,
    required String boutiqueId,
    required String emplacementId,
    required String gerantId,
    required Role role,
    required EnregistrerInventaire enregistrerInventaire,
  }) async {
    if (role != Role.gerant) {
      return const Echec<ResumeDInventaire>(
        PermissionRefusee("seul le gerant peut valider la correction du stock"),
      );
    }
    final session = await (_base.select(_base.sessionsDInventaire)
          ..where((table) => table.id.equals(sessionId)))
        .getSingleOrNull();
    if (session == null || session.boutiqueId != boutiqueId) {
      return const Echec<ResumeDInventaire>(
        PermissionRefusee("verification introuvable"),
      );
    }
    if (session.statut == StatutDInventaire.valide) {
      return const Echec<ResumeDInventaire>(
        PermissionRefusee("cette verification est deja validee"),
      );
    }
    final lignes = await (_base.select(_base.lignesDInventaire)
          ..where((table) => table.sessionId.equals(sessionId)))
        .get();
    final resultat = await enregistrerInventaire.executer(
      DemandeDInventaire(
        inventaireId: sessionId,
        boutiqueId: boutiqueId,
        emplacementId: emplacementId,
        utilisateurId: gerantId,
        role: role,
        note: "verification programmee",
        lignes: [
          for (final ligne in lignes)
            LigneDeComptage(
              declinaisonId: ligne.declinaisonId,
              lotId: ligne.lotId,
              quantiteComptee: Quantite(ligne.trouve),
            ),
        ],
      ),
    );
    if (resultat.valeurOuNull != null) {
      await (_base.update(_base.sessionsDInventaire)
            ..where((table) => table.id.equals(sessionId)))
          .write(
        SessionsDInventaireCompanion(
          statut: const Value(StatutDInventaire.valide),
          valideLe: Value(_horloge.maintenant().toUtc()),
          validePar: Value(gerantId),
        ),
      );
    }
    return resultat;
  }

  Future<List<ResumeSessionDInventaire>> listerSessions(
    String boutiqueId, {
    Role role = Role.gerant,
    String? utilisateurId,
  }) async {
    final noms = await _nomsUtilisateurs(boutiqueId);
    final sessions = await (_base.select(_base.sessionsDInventaire)
          ..where((table) => table.boutiqueId.equals(boutiqueId))
          ..orderBy([(table) => OrderingTerm.desc(table.creeLe)]))
        .get();
    final resultat = <ResumeSessionDInventaire>[];
    for (final session in sessions) {
      if (role == Role.vendeur &&
          utilisateurId != null &&
          session.utilisateurId != utilisateurId) {
        continue;
      }
      final lignes = await (_base.select(_base.lignesDInventaire)
            ..where((table) => table.sessionId.equals(session.id)))
          .get();
      final saisies = [
        for (final l in lignes)
          SaisieDeVerification(
            declinaisonId: l.declinaisonId,
            lotId: l.lotId,
            attendu: l.attendu,
            trouve: l.trouve,
            conforme: l.conforme,
          ),
      ];
      final comptage = CalculInventaire.compter(saisies);
      String? nomValidateur;
      if (session.validePar != null) {
        nomValidateur = noms[session.validePar!];
      }
      resultat.add(
        ResumeSessionDInventaire(
          id: session.id,
          creeLe: session.creeLe,
          personne: noms[session.utilisateurId] ?? "Inconnu",
          statut: session.statut,
          produitsVerifies: comptage.verifies,
          manquants: comptage.manquants,
          enTrop: comptage.enTrop,
          valideLe: session.valideLe,
          validePar: nomValidateur,
        ),
      );
    }
    return resultat;
  }

  Future<Map<String, String>> _nomsUtilisateurs(String boutiqueId) async {
    final utilisateurs = await (_base.select(_base.utilisateurs)
          ..where((table) => table.boutiqueId.equals(boutiqueId)))
        .get();
    return {for (final u in utilisateurs) u.id: u.nom};
  }
}
