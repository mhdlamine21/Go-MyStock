import "dart:convert";

import "package:drift/drift.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/depots/depot_de_produits.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/fiche_de_produit.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/ligne_de_stock_produit.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/catalogue/donnees/produit_json.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/operation_en_attente.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/identifiants/generateur_d_identifiants.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

class DepotDeProduitsLocal implements DepotDeProduits {
  DepotDeProduitsLocal(this._base, this._horloge, this._generateur);

  final BaseLocale _base;
  final Horloge _horloge;
  final GenerateurDIdentifiants _generateur;

  // chaque changement du catalogue part au serveur avec l'etat complet du produit
  // appele dans la transaction du changement : donnees et operation sont ecrites ensemble
  Future<void> _enfilerLeProduit(String produitId) async {
    final produit = await (_base.select(_base.produits)
          ..where((table) => table.id.equals(produitId)))
        .getSingle();
    final declinaisons = await (_base.select(_base.declinaisons)
          ..where((table) => table.produitId.equals(produitId))
          ..orderBy([(table) => OrderingTerm.asc(table.id)]))
        .get();
    await _base.into(_base.operationsEnAttente).insert(
          OperationsEnAttenteCompanion.insert(
            id: _generateur.suivant(),
            typeDOperation: TypeDOperation.produit,
            chargeJson: jsonEncode(produitVersJson(produit, declinaisons)),
            statut: StatutOperation.enAttente,
            creeLe: _horloge.maintenant(),
          ),
        );
  }

  // le stock est la somme des mouvements : aucune colonne de stock a tenir a jour
  static const String _REQUETE_LISTE = """
    SELECT
      d.id AS declinaison_id,
      p.id AS produit_id,
      p.nom AS produit_nom,
      d.libelle AS declinaison_libelle,
      d.est_par_defaut AS est_par_defaut,
      p.unite_de_base AS unite_de_base,
      p.chemin_photo AS chemin_photo,
      d.prix_de_vente AS prix_de_vente,
      d.seuil_d_alerte AS seuil_d_alerte,
      COALESCE(
        (SELECT SUM(m.variation) FROM mouvements_de_stock m WHERE m.declinaison_id = d.id),
        0
      ) AS stock
    FROM declinaisons d
    JOIN produits p ON p.id = d.produit_id
    WHERE p.boutique_id = ? AND p.est_archive = 0 AND d.est_archive = 0
      AND (? = '' OR p.nom LIKE ? OR d.libelle LIKE ? OR d.code_barres LIKE ?)
    ORDER BY p.nom, d.libelle
  """;

  @override
  Future<bool> codeBarresExiste({required String boutiqueId, required String codeBarres}) async {
    final requete = _base.select(_base.declinaisons).join([
      innerJoin(_base.produits, _base.produits.id.equalsExp(_base.declinaisons.produitId)),
    ])..where(
      _base.produits.boutiqueId.equals(boutiqueId) &
          _base.declinaisons.codeBarres.equals(codeBarres),
    );
    final lignes = await (requete..limit(1)).get();
    return lignes.isNotEmpty;
  }

  @override
  Future<bool> codeBarresPrisParUnAutre({
    required String boutiqueId,
    required String codeBarres,
    required String declinaisonId,
  }) async {
    final requete = _base.select(_base.declinaisons).join([
      innerJoin(_base.produits, _base.produits.id.equalsExp(_base.declinaisons.produitId)),
    ])..where(
      _base.produits.boutiqueId.equals(boutiqueId) &
          _base.declinaisons.codeBarres.equals(codeBarres) &
          _base.declinaisons.id.equals(declinaisonId).not(),
    );
    final lignes = await (requete..limit(1)).get();
    return lignes.isNotEmpty;
  }

  @override
  Future<FicheDeProduit?> trouverFiche(String declinaisonId) async {
    final requete = _base.select(_base.declinaisons).join([
      innerJoin(_base.produits, _base.produits.id.equalsExp(_base.declinaisons.produitId)),
    ])..where(_base.declinaisons.id.equals(declinaisonId));
    final ligne = await (requete..limit(1)).getSingleOrNull();
    if (ligne == null) {
      return null;
    }
    final declinaison = ligne.readTable(_base.declinaisons);
    final produit = ligne.readTable(_base.produits);
    return FicheDeProduit(
      produitId: produit.id,
      declinaisonId: declinaison.id,
      boutiqueId: produit.boutiqueId,
      nom: produit.nom,
      unite: produit.uniteDeBase,
      prixDeVente: Montant(declinaison.prixDeVente),
      prixMinimum: _montantOuNul(declinaison.prixMinimum),
      estArchive: produit.estArchive || declinaison.estArchive,
      categorie: produit.categorie,
      codeBarres: declinaison.codeBarres,
      seuilDAlerte: declinaison.seuilDAlerte,
      cheminPhoto: produit.cheminPhoto,
    );
  }

  @override
  Future<void> modifierProduitSimple({
    required String declinaisonId,
    required String nom,
    required Montant prixDeVente,
    required DateTime modifieLe,
    String? categorie,
    Montant? prixMinimum,
    String? codeBarres,
    int? seuilDAlerte,
    String? auteurId,
    String? cheminPhoto,
  }) async {
    await _base.transaction(() async {
      final declinaison = await (_base.select(_base.declinaisons)
            ..where((table) => table.id.equals(declinaisonId)))
          .getSingle();
      await (_base.update(_base.produits)..where((table) => table.id.equals(declinaison.produitId)))
          .write(
        ProduitsCompanion(
          nom: Value(nom),
          categorie: Value(categorie),
          cheminPhoto: Value(cheminPhoto),
          modifieLe: Value(modifieLe.toUtc()),
        ),
      );
      if (declinaison.prixDeVente != prixDeVente.francs) {
        await _base.into(_base.historiquePrix).insert(
              HistoriquePrixCompanion.insert(
                id: _generateur.suivant(),
                declinaisonId: declinaisonId,
                ancienPrix: declinaison.prixDeVente,
                nouveauPrix: prixDeVente.francs,
                modifiePar: Value(auteurId),
                modifieLe: modifieLe.toUtc(),
              ),
            );
      }
      await (_base.update(_base.declinaisons)..where((table) => table.id.equals(declinaisonId)))
          .write(
        DeclinaisonsCompanion(
          prixDeVente: Value(prixDeVente.francs),
          prixMinimum: Value(prixMinimum?.francs),
          codeBarres: Value(codeBarres),
          seuilDAlerte: Value(seuilDAlerte),
          modifieLe: Value(modifieLe.toUtc()),
        ),
      );
      await _enfilerLeProduit(declinaison.produitId);
    });
  }

  @override
  Future<void> archiverProduit({
    required String declinaisonId,
    required DateTime modifieLe,
  }) async {
    await _base.transaction(() async {
      final declinaison = await (_base.select(_base.declinaisons)
            ..where((table) => table.id.equals(declinaisonId)))
          .getSingle();
      await (_base.update(_base.produits)..where((table) => table.id.equals(declinaison.produitId)))
          .write(
        ProduitsCompanion(estArchive: const Value(true), modifieLe: Value(modifieLe.toUtc())),
      );
      await (_base.update(_base.declinaisons)
            ..where((table) => table.produitId.equals(declinaison.produitId)))
          .write(
        DeclinaisonsCompanion(estArchive: const Value(true), modifieLe: Value(modifieLe.toUtc())),
      );
      await _enfilerLeProduit(declinaison.produitId);
    });
  }

  @override
  Future<List<FicheDeProduit>> listerArchives(String boutiqueId) async {
    final requete = _base.select(_base.declinaisons).join([
      innerJoin(_base.produits, _base.produits.id.equalsExp(_base.declinaisons.produitId)),
    ])
      ..where(
        _base.produits.boutiqueId.equals(boutiqueId) &
            (_base.produits.estArchive.equals(true) | _base.declinaisons.estArchive.equals(true)),
      )
      ..orderBy([OrderingTerm.asc(_base.produits.nom)]);
    final lignes = await requete.get();
    return lignes.map((ligne) {
      final declinaison = ligne.readTable(_base.declinaisons);
      final produit = ligne.readTable(_base.produits);
      return FicheDeProduit(
        produitId: produit.id,
        declinaisonId: declinaison.id,
        boutiqueId: produit.boutiqueId,
        nom: produit.nom,
        unite: produit.uniteDeBase,
        prixDeVente: Montant(declinaison.prixDeVente),
        prixMinimum: _montantOuNul(declinaison.prixMinimum),
        estArchive: true,
        categorie: produit.categorie,
        codeBarres: declinaison.codeBarres,
        seuilDAlerte: declinaison.seuilDAlerte,
        cheminPhoto: produit.cheminPhoto,
      );
    }).toList();
  }

  @override
  Future<void> restaurerProduit({
    required String declinaisonId,
    required DateTime modifieLe,
  }) async {
    await _base.transaction(() async {
      final declinaison = await (_base.select(_base.declinaisons)
            ..where((table) => table.id.equals(declinaisonId)))
          .getSingle();
      await (_base.update(_base.produits)..where((table) => table.id.equals(declinaison.produitId)))
          .write(
        ProduitsCompanion(estArchive: const Value(false), modifieLe: Value(modifieLe.toUtc())),
      );
      await (_base.update(_base.declinaisons)
            ..where((table) => table.produitId.equals(declinaison.produitId)))
          .write(
        DeclinaisonsCompanion(estArchive: const Value(false), modifieLe: Value(modifieLe.toUtc())),
      );
      await _enfilerLeProduit(declinaison.produitId);
    });
  }

  @override
  Future<void> creerProduitSimple({
    required String produitId,
    required String declinaisonId,
    required String boutiqueId,
    required String nom,
    required UniteDeBase unite,
    required Montant prixDeVente,
    required DateTime creeLe,
    String? categorie,
    String? codeBarres,
    int? seuilDAlerte,
    String? auteurId,
    String? cheminPhoto,
  }) async {
    await _base.transaction(() async {
      await _base.into(_base.produits).insert(
            ProduitsCompanion.insert(
              id: produitId,
              boutiqueId: boutiqueId,
              nom: nom,
              uniteDeBase: unite,
              creePar: Value(auteurId),
              cheminPhoto: Value(cheminPhoto),
              creeLe: creeLe,
              modifieLe: creeLe,
              categorie: Value(categorie),
            ),
          );
      await _base.into(_base.declinaisons).insert(
            DeclinaisonsCompanion.insert(
              id: declinaisonId,
              produitId: produitId,
              libelle: "Standard",
              prixDeVente: prixDeVente.francs,
              creeLe: creeLe,
              modifieLe: creeLe,
              codeBarres: Value(codeBarres),
              seuilDAlerte: Value(seuilDAlerte),
              estParDefaut: const Value(true),
            ),
          );
      await _enfilerLeProduit(produitId);
    });
  }

  @override
  Future<List<LigneDeStockProduit>> listerAvecStock({
    required String boutiqueId,
    String texte = "",
  }) async {
    final saisie = texte.replaceAll("%", "").replaceAll("_", "").trim();
    final motif = "%$saisie%";
    final lignes = await _base
        .customSelect(
          _REQUETE_LISTE,
          variables: [
            Variable.withString(boutiqueId),
            Variable.withString(saisie),
            Variable.withString(motif),
            Variable.withString(motif),
            Variable.withString(motif),
          ],
          readsFrom: {_base.declinaisons, _base.produits, _base.mouvementsDeStock},
        )
        .get();
    return lignes.map(_versLigne).toList();
  }

  LigneDeStockProduit _versLigne(QueryRow ligne) {
    var libelle = ligne.read<String>("produit_nom");
    if (!ligne.read<bool>("est_par_defaut")) {
      libelle = "$libelle ${ligne.read<String>("declinaison_libelle")}";
    }
    return LigneDeStockProduit(
      declinaisonId: ligne.read<String>("declinaison_id"),
      produitId: ligne.read<String>("produit_id"),
      libelle: libelle,
      unite: UniteDeBase.values.byName(ligne.read<String>("unite_de_base")),
      prixDeVente: Montant(ligne.read<int>("prix_de_vente")),
      stock: Quantite(ligne.read<int>("stock")),
      seuilDAlerte: ligne.read<int?>("seuil_d_alerte"),
      cheminPhoto: ligne.read<String?>("chemin_photo"),
    );
  }
}

Montant? _montantOuNul(int? francs) {
  if (francs == null) {
    return null;
  }
  return Montant(francs);
}
