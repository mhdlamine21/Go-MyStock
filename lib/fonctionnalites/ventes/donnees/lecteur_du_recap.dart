import "package:drift/drift.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/catalogue/donnees/unites_par_declinaison.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/services/calculateur_de_recap.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/types/montant.dart";

enum FiltreDuRecap { toutes, negociees, aPerte }

class ArticleVendu {
  const ArticleVendu({required this.libelle, required this.ligne, this.unite});

  final String libelle;
  final LigneDuRecap ligne;
  final UniteDeBase? unite;
}

class VenteSignalee {
  const VenteSignalee({
    required this.heure,
    required this.total,
    required this.vendeur,
    required this.articles,
    required this.recap,
  });

  final DateTime heure;
  final Montant total;
  final String vendeur;
  final List<ArticleVendu> articles;
  final RecapDuJour recap;

  bool correspond(FiltreDuRecap filtre) {
    switch (filtre) {
      case FiltreDuRecap.toutes:
        return true;
      case FiltreDuRecap.negociees:
        return recap.ventesNegociees > 0;
      case FiltreDuRecap.aPerte:
        return recap.ventesAPerte > 0;
    }
  }
}

class BilanDuJour {
  const BilanDuJour({required this.recap, required this.ventes});

  final RecapDuJour recap;
  final List<VenteSignalee> ventes;
}

class LecteurDuRecap {
  LecteurDuRecap(this._base);

  final BaseLocale _base;

  // reserve au gerant : « a perte » revele le cout
  Future<BilanDuJour?> lire({
    required String boutiqueId,
    required Role role,
    required DateTime depuis,
  }) async {
    if (role != Role.gerant) {
      return null;
    }
    final ventes = await (_base.select(_base.ventes)
          ..where(
            (table) =>
                table.boutiqueId.equals(boutiqueId) &
                table.creeLe.isBiggerOrEqualValue(depuis.toUtc()) &
                table.statut.equalsValue(StatutDeVente.validee),
          )
          ..orderBy([(table) => OrderingTerm.desc(table.creeLe)]))
        .get();

    final unites = await unitesParDeclinaison(_base);
    final toutes = <LigneDuRecap>[];
    final signalees = <VenteSignalee>[];
    for (final vente in ventes) {
      final articles = await _articlesDe(vente.id, unites);
      final lignes = articles.map((article) => article.ligne).toList();
      toutes.addAll(lignes);
      final recap = CalculateurDeRecap.calculer(lignes);
      if (recap.ventesNegociees > 0 || recap.ventesAPerte > 0) {
        signalees.add(
          VenteSignalee(
            heure: vente.creeLe,
            total: Montant(vente.total),
            vendeur: await _nomDe(vente.utilisateurId),
            articles: articles,
            recap: recap,
          ),
        );
      }
    }
    return BilanDuJour(recap: CalculateurDeRecap.calculer(toutes), ventes: signalees);
  }

  Future<String> _nomDe(String utilisateurId) async {
    final utilisateur = await (_base.select(_base.utilisateurs)
          ..where((table) => table.id.equals(utilisateurId)))
        .getSingleOrNull();
    if (utilisateur == null) {
      return "Vendeur inconnu";
    }
    return utilisateur.nom;
  }

  Future<List<ArticleVendu>> _articlesDe(String venteId, Map<String, UniteDeBase> unites) async {
    final lignes = await (_base.select(_base.lignesDeVente)
          ..where((table) => table.venteId.equals(venteId)))
        .get();
    final resultat = <ArticleVendu>[];
    for (final ligne in lignes) {
      final cout = await _coutLePlusHaut(venteId, ligne.declinaisonId);
      final souhaite = ligne.prixSouhaite;
      Montant? prixSouhaite;
      if (souhaite != null) {
        prixSouhaite = Montant(souhaite);
      }
      resultat.add(
        ArticleVendu(
          libelle: ligne.libelle,
          unite: unites[ligne.declinaisonId],
          ligne: LigneDuRecap(
            venteId: venteId,
            quantite: ligne.quantite,
            diviseurDePrix: ligne.diviseurDePrix,
            prixUnitaire: Montant(ligne.prixUnitaire),
            prixSouhaite: prixSouhaite,
            coutUnitaire: cout,
          ),
        ),
      );
    }
    return resultat;
  }

  // si la vente a pris dans plusieurs lots, on compare au plus cher
  Future<Montant?> _coutLePlusHaut(String venteId, String declinaisonId) async {
    final mouvements = await (_base.select(_base.mouvementsDeStock)
          ..where(
            (table) =>
                table.operationId.equals(venteId) & table.declinaisonId.equals(declinaisonId),
          ))
        .get();
    int? plusHaut;
    for (final mouvement in mouvements) {
      final lotId = mouvement.lotId;
      if (lotId == null) {
        continue;
      }
      final cout = await (_base.select(_base.coutsLots)
            ..where((table) => table.lotId.equals(lotId)))
          .getSingleOrNull();
      if (cout == null) {
        continue;
      }
      if (plusHaut == null || cout.coutUnitaire > plusHaut) {
        plusHaut = cout.coutUnitaire;
      }
    }
    if (plusHaut == null) {
      return null;
    }
    return Montant(plusHaut);
  }
}
