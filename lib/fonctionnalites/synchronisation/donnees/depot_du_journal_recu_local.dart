import "package:drift/drift.dart";

import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/depot_du_journal_recu.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/page_de_journal.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/mode_de_paiement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente.dart";
import "package:go_mystock/noyau/constantes.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/securite/role.dart";

// le journal est immuable : on ajoute ce qui manque, on ne modifie jamais une ligne presente
// l'ordre d'arrivee n'est pas garanti (une vente peut preceder le lot d'une autre reception),
// c'est pourquoi ces tables n'ont pas de cle etrangere vers le catalogue
class DepotDuJournalRecuLocal implements DepotDuJournalRecu {
  DepotDuJournalRecuLocal(this._base);

  final BaseLocale _base;

  @override
  Future<String?> curseur(String boutiqueId, RessourceDuJournal ressource) async {
    final ligne = await (_base.select(_base.curseursDeSynchro)
          ..where(
            (table) =>
                table.boutiqueId.equals(boutiqueId) &
                table.ressource.equals(ressource.nomServeur),
          ))
        .getSingleOrNull();
    return ligne?.curseur;
  }

  @override
  Future<ResultatDApplicationDuJournal> appliquer({
    required String boutiqueId,
    required RessourceDuJournal ressource,
    required PageDeJournal page,
  }) async {
    return _base.transaction(() async {
      var nouveaux = 0;
      var illisibles = 0;
      for (final document in page.documents) {
        try {
          if (await _ajouter(boutiqueId, ressource, document)) {
            nouveaux += 1;
          }
        } on Object {
          // document venu du reseau, champ manquant ou de mauvais type : ignore et compte
          illisibles += 1;
        }
      }
      final nouveauCurseur = page.curseur;
      if (nouveauCurseur != null) {
        await _base.into(_base.curseursDeSynchro).insertOnConflictUpdate(
              CurseursDeSynchroCompanion.insert(
                boutiqueId: boutiqueId,
                ressource: ressource.nomServeur,
                curseur: nouveauCurseur,
              ),
            );
      }
      return ResultatDApplicationDuJournal(nouveaux: nouveaux, illisibles: illisibles);
    });
  }

  // rend vrai quand la ligne est ajoutee, faux si elle existait ou vise une autre boutique
  Future<bool> _ajouter(
    String boutiqueId,
    RessourceDuJournal ressource,
    Map<Object?, Object?> json,
  ) {
    switch (ressource) {
      case RessourceDuJournal.lots:
        return _ajouterUnLot(json);
      case RessourceDuJournal.coutsDesLots:
        return _ajouterUnCout(json);
      case RessourceDuJournal.mouvements:
        return _ajouterUnMouvement(boutiqueId, json);
      case RessourceDuJournal.ventes:
        return _ajouterUneVente(boutiqueId, json);
      case RessourceDuJournal.utilisateurs:
        return _appliquerUnUtilisateur(boutiqueId, json);
      case RessourceDuJournal.reglages:
        return _appliquerLesReglages(boutiqueId, json);
    }
  }

  Future<bool> _ajouterUnLot(Map<Object?, Object?> json) async {
    final id = json["id"]! as String;
    final existant = await (_base.select(_base.lots)..where((table) => table.id.equals(id)))
        .getSingleOrNull();
    if (existant != null) {
      return false;
    }
    await _base.into(_base.lots).insert(
          LotsCompanion.insert(
            id: id,
            declinaisonId: json["declinaisonId"]! as String,
            numeroDeLot: json["numeroDeLot"]! as String,
            dateDeReception: DateTime.parse(json["dateDeReception"]! as String).toUtc(),
            datePeremption: Value(json["datePeremption"] as String?),
          ),
        );
    return true;
  }

  // le document de cout est range sous l'identifiant du lot
  Future<bool> _ajouterUnCout(Map<Object?, Object?> json) async {
    final lotId = json["lotId"]! as String;
    final existant = await (_base.select(_base.coutsLots)
          ..where((table) => table.lotId.equals(lotId)))
        .getSingleOrNull();
    if (existant != null) {
      return false;
    }
    await _base.into(_base.coutsLots).insert(
          CoutsLotsCompanion.insert(lotId: lotId, coutUnitaire: json["coutUnitaire"]! as int),
        );
    return true;
  }

  Future<bool> _ajouterUnMouvement(String boutiqueId, Map<Object?, Object?> json) async {
    if (json["boutiqueId"] != boutiqueId) {
      return false;
    }
    final id = json["id"]! as String;
    final existant = await (_base.select(_base.mouvementsDeStock)
          ..where((table) => table.id.equals(id)))
        .getSingleOrNull();
    if (existant != null) {
      return false;
    }
    await _base.into(_base.mouvementsDeStock).insert(
          MouvementsDeStockCompanion.insert(
            id: id,
            boutiqueId: boutiqueId,
            emplacementId: json["emplacementId"]! as String,
            declinaisonId: json["declinaisonId"]! as String,
            lotId: Value(json["lotId"] as String?),
            typeDeMouvement: TypeDeMouvement.values.byName(json["typeDeMouvement"]! as String),
            variation: json["variation"]! as int,
            horodatage: DateTime.parse(json["horodatage"]! as String).toUtc(),
            utilisateurId: json["utilisateurId"]! as String,
            operationId: json["operationId"]! as String,
            motif: Value(json["motif"] as String?),
          ),
        );
    return true;
  }

  // un compte recu n'a pas de code secret sur ce telephone : il faudra que le gerant le definisse
  // la version la plus recente gagne, comme pour le catalogue
  Future<bool> _appliquerUnUtilisateur(String boutiqueId, Map<Object?, Object?> json) async {
    if (json["boutiqueId"] != boutiqueId) {
      return false;
    }
    final id = json["id"]! as String;
    final role = Role.values.byName(json["role"]! as String);
    final modifieLe = DateTime.parse(json["modifieLe"]! as String).toUtc();
    final locale = await (_base.select(_base.utilisateurs)..where((table) => table.id.equals(id)))
        .getSingleOrNull();
    if (locale == null) {
      await _base.into(_base.utilisateurs).insert(
            UtilisateursCompanion.insert(
              id: id,
              boutiqueId: boutiqueId,
              nom: json["nom"]! as String,
              role: role,
              creeLe: modifieLe,
              modifieLe: Value(modifieLe),
              estActif: Value(json["estActif"]! as bool),
            ),
          );
      return true;
    }
    if (!modifieLe.isAfter(locale.modifieLe.toUtc())) {
      return false;
    }
    await (_base.update(_base.utilisateurs)..where((table) => table.id.equals(id))).write(
      UtilisateursCompanion(
        nom: Value(json["nom"]! as String),
        role: Value(role),
        estActif: Value(json["estActif"]! as bool),
        modifieLe: Value(modifieLe),
      ),
    );
    return true;
  }

  // le nom de la boutique suit la version la plus recente ; le delai de verrouillage local reste
  Future<bool> _appliquerLesReglages(String boutiqueId, Map<Object?, Object?> json) async {
    final nom = (json["nomDeBoutique"]! as String).trim();
    final modifieLe = DateTime.parse(json["modifieLe"]! as String).toUtc();
    if (nom.isEmpty || nom.length > LONGUEUR_NOM_DE_BOUTIQUE_MAXIMUM) {
      return false;
    }
    final locale = await (_base.select(_base.reglagesDeBoutique)
          ..where((table) => table.boutiqueId.equals(boutiqueId)))
        .getSingleOrNull();
    if (locale != null && !modifieLe.isAfter(locale.modifieLe.toUtc())) {
      return false;
    }
    var delai = DELAI_INACTIVITE_PAR_DEFAUT.inMinutes;
    if (locale != null) {
      delai = locale.delaiDInactiviteEnMinutes;
    }
    await (_base.update(_base.boutiques)..where((table) => table.id.equals(boutiqueId)))
        .write(BoutiquesCompanion(nom: Value(nom)));
    await _base.into(_base.reglagesDeBoutique).insertOnConflictUpdate(
          ReglagesDeBoutiqueCompanion.insert(
            boutiqueId: boutiqueId,
            delaiDInactiviteEnMinutes: delai,
            modifieLe: modifieLe,
          ),
        );
    return true;
  }

  // une vente passe de validee a annulee, jamais l'inverse, meme si un vieux document revient
  Future<bool> _reporterLAnnulation(LigneVente locale, Map<Object?, Object?> json) async {
    if (json["statut"] != StatutDeVente.annulee.name || locale.statut == StatutDeVente.annulee) {
      return false;
    }
    await (_base.update(_base.ventes)..where((table) => table.id.equals(locale.id))).write(
      const VentesCompanion(statut: Value(StatutDeVente.annulee)),
    );
    return true;
  }

  Future<bool> _ajouterUneVente(String boutiqueId, Map<Object?, Object?> json) async {
    if (json["boutiqueId"] != boutiqueId) {
      return false;
    }
    final id = json["id"]! as String;
    final existante = await (_base.select(_base.ventes)..where((table) => table.id.equals(id)))
        .getSingleOrNull();
    if (existante != null) {
      return _reporterLAnnulation(existante, json);
    }
    // lignes lues avant d'ecrire quoi que ce soit : une ligne abimee annule toute la vente
    final lignes = (json["lignes"]! as List<Object?>)
        .map((brute) => brute! as Map<Object?, Object?>)
        .map(
          (ligne) => LignesDeVenteCompanion.insert(
            id: ligne["id"]! as String,
            venteId: id,
            declinaisonId: ligne["declinaisonId"]! as String,
            libelle: ligne["libelle"]! as String,
            quantite: ligne["quantite"]! as int,
            prixUnitaire: ligne["prixUnitaire"]! as int,
            diviseurDePrix: Value(ligne["diviseurDePrix"]! as int),
            totalLigne: ligne["totalLigne"]! as int,
          ),
        )
        .toList();
    final vente = VentesCompanion.insert(
      id: id,
      boutiqueId: boutiqueId,
      emplacementId: json["emplacementId"]! as String,
      utilisateurId: json["utilisateurId"]! as String,
      creeLe: DateTime.parse(json["creeLe"]! as String).toUtc(),
      sousTotal: json["sousTotal"]! as int,
      remiseMontant: json["remiseMontant"]! as int,
      remisePourcentage: Value(json["remisePourcentage"] as int?),
      total: json["total"]! as int,
      modeDePaiement: ModeDePaiement.values.byName(json["modeDePaiement"]! as String),
      clientNom: Value(json["clientNom"] as String?),
      statut: StatutDeVente.values.byName(json["statut"]! as String),
      derogationMotif: Value(json["motifDerogation"] as String?),
      remiseApprouveePar: Value(json["remiseApprouveePar"] as String?),
    );
    await _base.into(_base.ventes).insert(vente);
    for (final ligne in lignes) {
      await _base.into(_base.lignesDeVente).insert(ligne, mode: InsertMode.insertOrIgnore);
    }
    return true;
  }
}
