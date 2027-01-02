import "package:drift/drift.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/conditionnement.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/identifiants/generateur_d_identifiants.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";

class DepotDeConditionnementsLocal {
  DepotDeConditionnementsLocal(this._base, this._generateur);

  final BaseLocale _base;
  final GenerateurDIdentifiants _generateur;

  Future<List<Conditionnement>> lister(String declinaisonId) async {
    final lignes = await (_base.select(_base.conditionnements)
          ..where((table) => table.declinaisonId.equals(declinaisonId)))
        .get();
    return [
      for (final l in lignes)
        Conditionnement(
          id: l.id,
          declinaisonId: l.declinaisonId,
          nom: l.nom,
          quantiteEnBase: l.quantiteEnBase,
          prixDeVente: l.prixDeVente,
        ),
    ];
  }

  Future<Map<String, List<Conditionnement>>> listerParBoutique(String boutiqueId) async {
    final produits = await (_base.select(_base.produits)
          ..where((table) => table.boutiqueId.equals(boutiqueId)))
        .get();
    final idsProduits = {for (final p in produits) p.id};
    final declinaisons = await _base.select(_base.declinaisons).get();
    final idsDecl = {
      for (final d in declinaisons)
        if (idsProduits.contains(d.produitId)) d.id,
    };
    final lignes = await _base.select(_base.conditionnements).get();
    final parDecl = <String, List<Conditionnement>>{};
    for (final l in lignes) {
      if (!idsDecl.contains(l.declinaisonId)) {
        continue;
      }
      parDecl.putIfAbsent(l.declinaisonId, () => []).add(
            Conditionnement(
              id: l.id,
              declinaisonId: l.declinaisonId,
              nom: l.nom,
              quantiteEnBase: l.quantiteEnBase,
              prixDeVente: l.prixDeVente,
            ),
          );
    }
    return parDecl;
  }

  Future<String?> ajouter({
    required String declinaisonId,
    required String nom,
    required int quantiteEnBase,
    int? prixDeVente,
  }) async {
    final propre = nom.trim();
    if (propre.isEmpty || quantiteEnBase <= 0) {
      return null;
    }
    final id = _generateur.suivant();
    await _base.into(_base.conditionnements).insert(
          ConditionnementsCompanion.insert(
            id: id,
            declinaisonId: declinaisonId,
            nom: propre,
            quantiteEnBase: quantiteEnBase,
            prixDeVente: Value(prixDeVente),
          ),
        );
    return id;
  }

  Future<void> supprimer(String id) async {
    await (_base.delete(_base.conditionnements)..where((table) => table.id.equals(id))).go();
  }
}

final fournisseurDepotDeConditionnements = Provider<DepotDeConditionnementsLocal>((ref) {
  return DepotDeConditionnementsLocal(
    ref.watch(fournisseurBaseLocale),
    ref.watch(fournisseurGenerateurDIdentifiants),
  );
});
