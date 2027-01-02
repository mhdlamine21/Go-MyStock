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
        ),
    ];
  }

  Future<String?> ajouter({
    required String declinaisonId,
    required String nom,
    required int quantiteEnBase,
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
