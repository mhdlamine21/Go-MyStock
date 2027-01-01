import "package:drift/drift.dart";

import "package:go_mystock/fonctionnalites/catalogue/donnees/unites_par_declinaison.dart";
import "package:go_mystock/fonctionnalites/rapports/domaine/depots/depot_de_rapports.dart";
import "package:go_mystock/fonctionnalites/rapports/domaine/entites/declaration_de_perte.dart";
import "package:go_mystock/fonctionnalites/rapports/domaine/entites/sortie_perdue.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

class DepotDeRapportsLocal implements DepotDeRapports {
  DepotDeRapportsLocal(this._base);

  static const List<TypeDeMouvement> TYPES_DE_PERTE = [
    TypeDeMouvement.perte,
    TypeDeMouvement.casse,
    TypeDeMouvement.don,
  ];

  final BaseLocale _base;

  @override
  Future<List<SortiePerdue>> sortiesPerdues({
    required String boutiqueId,
    required DateTime debut,
    required DateTime fin,
  }) async {
    final mouvements = await (_base.select(_base.mouvementsDeStock)
          ..where(
            (table) =>
                table.boutiqueId.equals(boutiqueId) &
                table.typeDeMouvement.isInValues(TYPES_DE_PERTE) &
                table.horodatage.isBiggerOrEqualValue(debut.toUtc()) &
                table.horodatage.isSmallerThanValue(fin.toUtc()),
          ))
        .get();
    if (mouvements.isEmpty) {
      return const [];
    }

    final couts = await _coutsParLot(mouvements.map((ligne) => ligne.lotId).nonNulls.toSet());
    final diviseurs = await _diviseursParDeclinaison(
      mouvements.map((ligne) => ligne.declinaisonId).toSet(),
    );

    final sorties = <SortiePerdue>[];
    for (final ligne in mouvements) {
      final lotId = ligne.lotId;
      Montant? cout;
      if (lotId != null) {
        cout = couts[lotId];
      }
      sorties.add(
        SortiePerdue(
          operationId: ligne.operationId,
          type: ligne.typeDeMouvement,
          motif: ligne.motif ?? "Sans motif",
          // la variation d'une sortie est negative : la perte est sa valeur absolue
          quantite: Quantite(ligne.variation.abs()),
          diviseurDePrix: diviseurs[ligne.declinaisonId] ?? 1,
          coutUnitaire: cout,
        ),
      );
    }
    return sorties;
  }

  @override
  Future<List<DeclarationDePerte>> declarationsDePertes({
    required String boutiqueId,
    required DateTime debut,
    required DateTime fin,
  }) async {
    final mouvements = await (_base.select(_base.mouvementsDeStock)
          ..where(
            (table) =>
                table.boutiqueId.equals(boutiqueId) &
                table.typeDeMouvement.isInValues(TYPES_DE_PERTE) &
                table.horodatage.isBiggerOrEqualValue(debut.toUtc()) &
                table.horodatage.isSmallerThanValue(fin.toUtc()),
          )
          ..orderBy([(table) => OrderingTerm.desc(table.horodatage)]))
        .get();
    if (mouvements.isEmpty) {
      return const [];
    }

    final couts = await _coutsParLot(mouvements.map((ligne) => ligne.lotId).nonNulls.toSet());
    final diviseurs = await _diviseursParDeclinaison(
      mouvements.map((ligne) => ligne.declinaisonId).toSet(),
    );
    final libelles = await _libellesParDeclinaison(
      mouvements.map((ligne) => ligne.declinaisonId).toSet(),
    );
    final noms = await _nomsParUtilisateur(mouvements.map((ligne) => ligne.utilisateurId).toSet());

    // une declaration peut toucher plusieurs lots : on additionne les quantites et les valeurs
    final groupes = <String, List<LigneMouvement>>{};
    for (final ligne in mouvements) {
      groupes.putIfAbsent(ligne.operationId, () => []).add(ligne);
    }
    final unites = await unitesParDeclinaison(_base);
    final declarations = <DeclarationDePerte>[];
    for (final lignes in groupes.values) {
      final premiere = lignes.first;
      final diviseur = diviseurs[premiere.declinaisonId] ?? 1;
      var quantite = 0;
      var valeur = Montant.zero;
      var aUnCout = false;
      var estIncomplete = false;
      for (final ligne in lignes) {
        final unites = ligne.variation.abs();
        quantite += unites;
        final lotId = ligne.lotId;
        Montant? cout;
        if (lotId != null) {
          cout = couts[lotId];
        }
        if (cout == null) {
          estIncomplete = true;
          continue;
        }
        aUnCout = true;
        valeur = valeur + cout.fois(unites, diviseur: diviseur);
      }
      Montant? valeurConnue;
      if (aUnCout) {
        valeurConnue = valeur;
      }
      declarations.add(
        DeclarationDePerte(
          operationId: premiere.operationId,
          type: premiere.typeDeMouvement,
          motif: premiere.motif ?? "Sans motif",
          produitLibelle: libelles[premiere.declinaisonId] ?? "Produit supprimé",
          quantite: Quantite(quantite),
          diviseurDePrix: diviseur,
          declarantNom: noms[premiere.utilisateurId] ?? "Utilisateur inconnu",
          declareLe: premiere.horodatage.toUtc(),
          unite: unites[premiere.declinaisonId],
          valeurDAchat: valeurConnue,
          estValeurIncomplete: estIncomplete,
        ),
      );
    }
    return declarations;
  }

  Future<Map<String, String>> _libellesParDeclinaison(Set<String> declinaisonIds) async {
    final declinaisons = await (_base.select(_base.declinaisons)
          ..where((table) => table.id.isIn(declinaisonIds)))
        .get();
    final produits = await (_base.select(_base.produits)
          ..where((table) => table.id.isIn(declinaisons.map((ligne) => ligne.produitId))))
        .get();
    final nomParProduit = {for (final produit in produits) produit.id: produit.nom};
    final libelles = <String, String>{};
    for (final declinaison in declinaisons) {
      final nom = nomParProduit[declinaison.produitId] ?? "Produit";
      if (declinaison.estParDefaut) {
        libelles[declinaison.id] = nom;
      } else {
        libelles[declinaison.id] = "$nom ${declinaison.libelle}";
      }
    }
    return libelles;
  }

  Future<Map<String, String>> _nomsParUtilisateur(Set<String> utilisateurIds) async {
    final utilisateurs = await (_base.select(_base.utilisateurs)
          ..where((table) => table.id.isIn(utilisateurIds)))
        .get();
    return {for (final utilisateur in utilisateurs) utilisateur.id: utilisateur.nom};
  }

  Future<Map<String, Montant>> _coutsParLot(Set<String> lotIds) async {
    if (lotIds.isEmpty) {
      return const {};
    }
    final lignes = await (_base.select(_base.coutsLots)
          ..where((table) => table.lotId.isIn(lotIds)))
        .get();
    return {for (final ligne in lignes) ligne.lotId: Montant(ligne.coutUnitaire)};
  }

  Future<Map<String, int>> _diviseursParDeclinaison(Set<String> declinaisonIds) async {
    final declinaisons = await (_base.select(_base.declinaisons)
          ..where((table) => table.id.isIn(declinaisonIds)))
        .get();
    final produitIds = declinaisons.map((ligne) => ligne.produitId).toSet();
    final produits = await (_base.select(_base.produits)
          ..where((table) => table.id.isIn(produitIds)))
        .get();
    final diviseurParProduit = <String, int>{
      for (final produit in produits) produit.id: produit.uniteDeBase.diviseurDePrix,
    };
    return {
      for (final declinaison in declinaisons)
        declinaison.id: diviseurParProduit[declinaison.produitId] ?? 1,
    };
  }
}
