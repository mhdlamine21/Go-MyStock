import "package:drift/drift.dart";

import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/depot_du_catalogue_recu.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/lot_de_catalogue.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";

class DepotDuCatalogueRecuLocal implements DepotDuCatalogueRecu {
  DepotDuCatalogueRecuLocal(this._base);

  final BaseLocale _base;

  static const String _RESSOURCE = "catalogue";

  @override
  Future<String?> curseur(String boutiqueId) async {
    final ligne = await (_base.select(_base.curseursDeSynchro)
          ..where(
            (table) => table.boutiqueId.equals(boutiqueId) & table.ressource.equals(_RESSOURCE),
          ))
        .getSingleOrNull();
    return ligne?.curseur;
  }

  @override
  Future<ResultatDApplication> appliquer({
    required String boutiqueId,
    required LotDeCatalogue lot,
  }) async {
    return _base.transaction(() async {
      var produitsAppliques = 0;
      var declinaisonsAppliquees = 0;
      var codesEnDouble = 0;

      // produits d'abord : les declinaisons y sont attachees par cle etrangere
      for (final recu in lot.produits) {
        if (recu.boutiqueId != boutiqueId) {
          continue;
        }
        if (await _fusionnerLeProduit(recu)) {
          produitsAppliques += 1;
        }
      }
      for (final recue in lot.declinaisons) {
        final produit = await (_base.select(_base.produits)
              ..where((table) => table.id.equals(recue.produitId)))
            .getSingleOrNull();
        // produit d'une autre boutique ou inconnu : rien a rattacher
        if (produit == null || produit.boutiqueId != boutiqueId) {
          continue;
        }
        if (await _fusionnerLaDeclinaison(recue)) {
          declinaisonsAppliquees += 1;
          if (await _codeEstEnDouble(recue, boutiqueId)) {
            codesEnDouble += 1;
          }
        }
      }

      final nouveau = lot.curseur;
      if (nouveau != null) {
        await _base.into(_base.curseursDeSynchro).insertOnConflictUpdate(
              CurseursDeSynchroCompanion.insert(
                boutiqueId: boutiqueId,
                ressource: _RESSOURCE,
                curseur: nouveau,
              ),
            );
      }
      return ResultatDApplication(
        produitsAppliques: produitsAppliques,
        declinaisonsAppliquees: declinaisonsAppliquees,
        nombreDeCodesEnDouble: codesEnDouble,
      );
    });
  }

  // rend vrai quand la ligne locale a ete creee ou remplacee
  Future<bool> _fusionnerLeProduit(ProduitRecu recu) async {
    final local = await (_base.select(_base.produits)
          ..where((table) => table.id.equals(recu.id)))
        .getSingleOrNull();
    if (local == null) {
      await _base.into(_base.produits).insert(
            ProduitsCompanion.insert(
              id: recu.id,
              boutiqueId: recu.boutiqueId,
              nom: recu.nom,
              uniteDeBase: recu.unite,
              creeLe: recu.creeLe,
              modifieLe: recu.modifieLe,
              categorie: Value(recu.categorie),
              estArchive: Value(recu.estArchive),
            ),
          );
      return true;
    }
    // egal ou plus ancien : la version locale gagne, elle part deja au serveur si besoin
    if (!recu.modifieLe.isAfter(local.modifieLe)) {
      return false;
    }
    await (_base.update(_base.produits)..where((table) => table.id.equals(recu.id))).write(
      ProduitsCompanion(
        nom: Value(recu.nom),
        categorie: Value(recu.categorie),
        estArchive: Value(recu.estArchive),
        modifieLe: Value(recu.modifieLe),
      ),
    );
    return true;
  }

  Future<bool> _fusionnerLaDeclinaison(DeclinaisonRecue recue) async {
    final local = await (_base.select(_base.declinaisons)
          ..where((table) => table.id.equals(recue.id)))
        .getSingleOrNull();
    if (local == null) {
      await _base.into(_base.declinaisons).insert(
            DeclinaisonsCompanion.insert(
              id: recue.id,
              produitId: recue.produitId,
              libelle: recue.libelle,
              prixDeVente: recue.prixDeVente,
              creeLe: recue.creeLe,
              modifieLe: recue.modifieLe,
              codeBarres: Value(recue.codeBarres),
              seuilDAlerte: Value(recue.seuilDAlerte),
              estParDefaut: Value(recue.estParDefaut),
              estArchive: Value(recue.estArchive),
            ),
          );
      return true;
    }
    if (!recue.modifieLe.isAfter(local.modifieLe)) {
      return false;
    }
    await (_base.update(_base.declinaisons)..where((table) => table.id.equals(recue.id))).write(
      DeclinaisonsCompanion(
        libelle: Value(recue.libelle),
        codeBarres: Value(recue.codeBarres),
        prixDeVente: Value(recue.prixDeVente),
        seuilDAlerte: Value(recue.seuilDAlerte),
        estArchive: Value(recue.estArchive),
        modifieLe: Value(recue.modifieLe),
      ),
    );
    return true;
  }

  Future<bool> _codeEstEnDouble(DeclinaisonRecue recue, String boutiqueId) async {
    final code = recue.codeBarres;
    if (code == null) {
      return false;
    }
    final requete = _base.select(_base.declinaisons).join([
      innerJoin(_base.produits, _base.produits.id.equalsExp(_base.declinaisons.produitId)),
    ])..where(
      _base.produits.boutiqueId.equals(boutiqueId) &
          _base.declinaisons.codeBarres.equals(code) &
          _base.declinaisons.id.equals(recue.id).not(),
    );
    final lignes = await (requete..limit(1)).get();
    return lignes.isNotEmpty;
  }
}
