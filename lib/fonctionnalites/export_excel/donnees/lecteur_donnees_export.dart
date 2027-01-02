import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/export_excel/domaine/entites/options_export_excel.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";
import "package:go_mystock/noyau/types/erreur_metier.dart";
import "package:go_mystock/noyau/types/resultat.dart";

final class ExportRefuse extends ErreurMetier {
  const ExportRefuse(String message) : super("export_refuse", message);
}

// lit et filtre les donnees pour l'export Excel : strictement reserve au gerant
class LecteurDonneesExport {
  LecteurDonneesExport(this._base);

  final BaseLocale _base;

  bool _dansPeriode(DateTime instant, FiltresExportExcel filtres) {
    final jour = DateCalendaire.depuis(instant.toLocal());
    if (jour.estAvant(filtres.debut) || jour.estApres(filtres.fin)) {
      return false;
    }
    return true;
  }

  Future<Resultat<List<FeuilleExport>>> charger({
    required String boutiqueId,
    required Role role,
    required FiltresExportExcel filtres,
  }) async {
    if (!estAutoriseExportExcel(role)) {
      return const Echec<List<FeuilleExport>>(
        ExportRefuse("Seul le gérant peut exporter les données en Excel."),
      );
    }
    if (filtres.types.isEmpty) {
      return const Echec<List<FeuilleExport>>(
        ExportRefuse("Choisissez au moins un type de données à exporter."),
      );
    }

    final utilisateurs = await (_base.select(_base.utilisateurs)
          ..where((t) => t.boutiqueId.equals(boutiqueId)))
        .get();
    final nomUtil = {for (final u in utilisateurs) u.id: u.nom};

    final produits = await (_base.select(_base.produits)
          ..where((t) => t.boutiqueId.equals(boutiqueId)))
        .get();
    final produitParId = {for (final p in produits) p.id: p};

    final toutesDecl = await _base.select(_base.declinaisons).get();
    final declParId = {
      for (final d in toutesDecl)
        if (produitParId.containsKey(d.produitId)) d.id: d,
    };

    final clients = await (_base.select(_base.clients)
          ..where((t) => t.boutiqueId.equals(boutiqueId)))
        .get();
    final clientParId = {for (final c in clients) c.id: c};

    final resumeFiltres = filtres.resumeTexte();
    final catFiltre = filtres.categorie?.trim().toLowerCase();
    final clientFiltre = filtres.clientNom?.trim().toLowerCase();

    bool okCategorie(String? declinaisonId) {
      if (catFiltre == null || catFiltre.isEmpty) {
        return true;
      }
      final d = declParId[declinaisonId];
      if (d == null) {
        return false;
      }
      final p = produitParId[d.produitId];
      return (p?.categorie ?? "").trim().toLowerCase() == catFiltre;
    }

    bool okPersonne(String? auteurId) {
      final cible = filtres.utilisateurId;
      if (cible == null || cible.isEmpty) {
        return true;
      }
      return auteurId == cible;
    }

    bool okClient(String? nom) {
      if (clientFiltre == null || clientFiltre.isEmpty) {
        return true;
      }
      return (nom ?? "").toLowerCase().contains(clientFiltre);
    }

    final feuilles = <FeuilleExport>[];

    if (filtres.types.contains(TypeDonneeExport.produits)) {
      final lignes = <List<CelluleExport>>[];
      for (final p in produits) {
        if (!_dansPeriode(p.creeLe, filtres) || !okPersonne(p.creePar)) {
          continue;
        }
        if (catFiltre != null &&
            catFiltre.isNotEmpty &&
            (p.categorie ?? "").trim().toLowerCase() != catFiltre) {
          continue;
        }
        lignes.add([
          CelluleDate(p.creeLe),
          CelluleTexte(p.nom),
          CelluleTexte(p.categorie ?? ""),
          CelluleTexte(p.uniteDeBase.name),
          CelluleTexte(nomUtil[p.creePar] ?? ""),
        ]);
      }
      feuilles.add(
        FeuilleExport(
          nom: TypeDonneeExport.produits.nomFeuille,
          titre: TypeDonneeExport.produits.libelle,
          resumeFiltres: resumeFiltres,
          entetes: const ["Date", "Produit", "Catégorie", "Unité", "Ajouté par"],
          lignes: lignes,
          ligneTotal: [
            const CelluleTexte("TOTAL"),
            CelluleNombre(lignes.length),
            const CelluleTexte(""),
            const CelluleTexte(""),
            const CelluleTexte(""),
          ],
        ),
      );
    }

    final mouvements = await (_base.select(_base.mouvementsDeStock)
          ..where((t) => t.boutiqueId.equals(boutiqueId)))
        .get();

    if (filtres.types.contains(TypeDonneeExport.entreesStock)) {
      final lignes = <List<CelluleExport>>[];
      var totalQte = 0;
      for (final m in mouvements) {
        if (m.typeDeMouvement != TypeDeMouvement.reception) {
          continue;
        }
        if (!_dansPeriode(m.horodatage, filtres) ||
            !okPersonne(m.utilisateurId) ||
            !okCategorie(m.declinaisonId)) {
          continue;
        }
        final d = declParId[m.declinaisonId];
        String? nomProduit;
        String? catProduit;
        if (d != null) {
          final p = produitParId[d.produitId];
          nomProduit = p?.nom;
          catProduit = p?.categorie;
        }
        totalQte += m.variation;
        lignes.add([
          CelluleDate(m.horodatage),
          CelluleTexte(nomProduit ?? m.declinaisonId),
          CelluleTexte(catProduit ?? ""),
          CelluleNombre(m.variation),
          CelluleTexte(nomUtil[m.utilisateurId] ?? ""),
        ]);
      }
      feuilles.add(
        FeuilleExport(
          nom: TypeDonneeExport.entreesStock.nomFeuille,
          titre: TypeDonneeExport.entreesStock.libelle,
          resumeFiltres: resumeFiltres,
          entetes: const ["Date", "Produit", "Catégorie", "Quantité (base)", "Auteur"],
          lignes: lignes,
          ligneTotal: [
            const CelluleTexte("TOTAL"),
            const CelluleTexte(""),
            const CelluleTexte(""),
            CelluleNombre(totalQte),
            const CelluleTexte(""),
          ],
        ),
      );
    }

    if (filtres.types.contains(TypeDonneeExport.changementsPrix)) {
      final histo = await _base.select(_base.historiquePrix).get();
      final lignes = <List<CelluleExport>>[];
      for (final h in histo) {
        if (!declParId.containsKey(h.declinaisonId)) {
          continue;
        }
        if (!_dansPeriode(h.modifieLe, filtres) ||
            !okPersonne(h.modifiePar) ||
            !okCategorie(h.declinaisonId)) {
          continue;
        }
        final d = declParId[h.declinaisonId];
        String? nomProduit;
        if (d != null) {
          nomProduit = produitParId[d.produitId]?.nom;
        }
        lignes.add([
          CelluleDate(h.modifieLe),
          CelluleTexte(nomProduit ?? h.declinaisonId),
          CelluleNombre(h.ancienPrix),
          CelluleNombre(h.nouveauPrix),
          CelluleTexte(nomUtil[h.modifiePar] ?? ""),
        ]);
      }
      feuilles.add(
        FeuilleExport(
          nom: TypeDonneeExport.changementsPrix.nomFeuille,
          titre: TypeDonneeExport.changementsPrix.libelle,
          resumeFiltres: resumeFiltres,
          entetes: const ["Date", "Produit", "Ancien prix", "Nouveau prix", "Modifié par"],
          lignes: lignes,
          ligneTotal: [
            const CelluleTexte("TOTAL"),
            CelluleNombre(lignes.length),
            const CelluleTexte(""),
            const CelluleTexte(""),
            const CelluleTexte(""),
          ],
        ),
      );
    }

    final ventes = await (_base.select(_base.ventes)
          ..where((t) => t.boutiqueId.equals(boutiqueId)))
        .get();
    final lignesVenteDb = await _base.select(_base.lignesDeVente).get();
    final lignesParVente = <String, List<LigneDeVenteLocale>>{};
    for (final lv in lignesVenteDb) {
      lignesParVente.putIfAbsent(lv.venteId, () => []).add(lv);
    }

    if (filtres.types.contains(TypeDonneeExport.ventes)) {
      final lignes = <List<CelluleExport>>[];
      var totalVentes = 0;
      var totalRecu = 0;
      for (final v in ventes) {
        if (v.statut != StatutDeVente.validee) {
          continue;
        }
        if (!_dansPeriode(v.creeLe, filtres) ||
            !okPersonne(v.utilisateurId) ||
            !okClient(v.clientNom)) {
          continue;
        }
        final recu = v.montantRecu ?? v.total;
        totalVentes += v.total;
        totalRecu += recu;
        lignes.add([
          CelluleDate(v.creeLe),
          CelluleTexte(v.clientNom ?? "Comptoir"),
          CelluleTexte(nomUtil[v.utilisateurId] ?? ""),
          CelluleTexte(v.modeDePaiement.name),
          CelluleNombre(v.total),
          CelluleNombre(recu),
        ]);
      }
      feuilles.add(
        FeuilleExport(
          nom: TypeDonneeExport.ventes.nomFeuille,
          titre: TypeDonneeExport.ventes.libelle,
          resumeFiltres: resumeFiltres,
          entetes: const ["Date", "Client", "Vendeur", "Mode", "Total (F)", "Reçu (F)"],
          lignes: lignes,
          ligneTotal: [
            const CelluleTexte("TOTAL"),
            const CelluleTexte(""),
            const CelluleTexte(""),
            const CelluleTexte(""),
            CelluleNombre(totalVentes),
            CelluleNombre(totalRecu),
          ],
        ),
      );
    }

    final coutsLots = await _base.select(_base.coutsLots).get();
    final coutParLot = {for (final c in coutsLots) c.lotId: c.coutUnitaire};

    if (filtres.types.contains(TypeDonneeExport.benefices)) {
      final lignes = <List<CelluleExport>>[];
      var totalMarge = 0;
      for (final v in ventes) {
        if (v.statut != StatutDeVente.validee) {
          continue;
        }
        if (!_dansPeriode(v.creeLe, filtres) ||
            !okPersonne(v.utilisateurId) ||
            !okClient(v.clientNom)) {
          continue;
        }
        final lvs = lignesParVente[v.id] ?? const [];
        for (final lv in lvs) {
          if (!okCategorie(lv.declinaisonId)) {
            continue;
          }
          // cout unitaire estime a partir du premier mouvement de vente lie
          var coutUnitaire = 0;
          for (final m in mouvements) {
            if (m.operationId == v.id && m.declinaisonId == lv.declinaisonId && m.lotId != null) {
              final c = coutParLot[m.lotId!];
              if (c != null && c > coutUnitaire) {
                coutUnitaire = c;
              }
            }
          }
          final coutLigne = (coutUnitaire * lv.quantite) ~/ lv.diviseurDePrix;
          final marge = lv.totalLigne - coutLigne;
          totalMarge += marge;
          lignes.add([
            CelluleDate(v.creeLe),
            CelluleTexte(lv.libelle),
            CelluleNombre(lv.totalLigne),
            CelluleNombre(coutLigne),
            CelluleNombre(marge),
          ]);
        }
      }
      feuilles.add(
        FeuilleExport(
          nom: TypeDonneeExport.benefices.nomFeuille,
          titre: TypeDonneeExport.benefices.libelle,
          resumeFiltres: resumeFiltres,
          entetes: const ["Date", "Article", "Vente (F)", "Coût (F)", "Marge (F)"],
          lignes: lignes,
          ligneTotal: [
            const CelluleTexte("TOTAL"),
            const CelluleTexte(""),
            const CelluleTexte(""),
            const CelluleTexte(""),
            CelluleNombre(totalMarge),
          ],
        ),
      );
    }

    if (filtres.types.contains(TypeDonneeExport.pertes)) {
      final lignes = <List<CelluleExport>>[];
      var totalQte = 0;
      for (final m in mouvements) {
        if (m.typeDeMouvement != TypeDeMouvement.perte) {
          continue;
        }
        if (!_dansPeriode(m.horodatage, filtres) ||
            !okPersonne(m.utilisateurId) ||
            !okCategorie(m.declinaisonId)) {
          continue;
        }
        final d = declParId[m.declinaisonId];
        String? nomProduit;
        if (d != null) {
          nomProduit = produitParId[d.produitId]?.nom;
        }
        final qte = m.variation.abs();
        totalQte += qte;
        lignes.add([
          CelluleDate(m.horodatage),
          CelluleTexte(nomProduit ?? m.declinaisonId),
          CelluleTexte(m.motif ?? ""),
          CelluleNombre(qte),
          CelluleTexte(nomUtil[m.utilisateurId] ?? ""),
        ]);
      }
      feuilles.add(
        FeuilleExport(
          nom: TypeDonneeExport.pertes.nomFeuille,
          titre: TypeDonneeExport.pertes.libelle,
          resumeFiltres: resumeFiltres,
          entetes: const ["Date", "Produit", "Motif", "Quantité (base)", "Auteur"],
          lignes: lignes,
          ligneTotal: [
            const CelluleTexte("TOTAL"),
            const CelluleTexte(""),
            const CelluleTexte(""),
            CelluleNombre(totalQte),
            const CelluleTexte(""),
          ],
        ),
      );
    }

    final dettes = await (_base.select(_base.dettes)
          ..where((t) => t.boutiqueId.equals(boutiqueId)))
        .get();
    final paiements = await _base.select(_base.paiementsDette).get();

    if (filtres.types.contains(TypeDonneeExport.dettes)) {
      final lignes = <List<CelluleExport>>[];
      var totalInitial = 0;
      for (final d in dettes) {
        final client = clientParId[d.clientId];
        if (!_dansPeriode(d.creeLe, filtres) || !okClient(client?.nom)) {
          continue;
        }
        totalInitial += d.montantInitial;
        lignes.add([
          CelluleDate(d.creeLe),
          CelluleTexte(client?.nom ?? d.clientId),
          CelluleTexte(client?.telephone ?? ""),
          CelluleNombre(d.montantInitial),
          CelluleTexte(d.statut.name),
        ]);
      }
      feuilles.add(
        FeuilleExport(
          nom: TypeDonneeExport.dettes.nomFeuille,
          titre: TypeDonneeExport.dettes.libelle,
          resumeFiltres: resumeFiltres,
          entetes: const ["Date", "Client", "Téléphone", "Montant (F)", "Statut"],
          lignes: lignes,
          ligneTotal: [
            const CelluleTexte("TOTAL"),
            const CelluleTexte(""),
            const CelluleTexte(""),
            CelluleNombre(totalInitial),
            const CelluleTexte(""),
          ],
        ),
      );
    }

    if (filtres.types.contains(TypeDonneeExport.paiements)) {
      final detteParId = {for (final d in dettes) d.id: d};
      final lignes = <List<CelluleExport>>[];
      var totalPaye = 0;
      for (final p in paiements) {
        final d = detteParId[p.detteId];
        if (d == null) {
          continue;
        }
        final client = clientParId[d.clientId];
        if (!_dansPeriode(p.creeLe, filtres) ||
            !okPersonne(p.utilisateurId) ||
            !okClient(client?.nom)) {
          continue;
        }
        totalPaye += p.montant;
        lignes.add([
          CelluleDate(p.creeLe),
          CelluleTexte(client?.nom ?? d.clientId),
          CelluleTexte(p.modeDePaiement.name),
          CelluleNombre(p.montant),
          CelluleTexte(nomUtil[p.utilisateurId] ?? ""),
        ]);
      }
      feuilles.add(
        FeuilleExport(
          nom: TypeDonneeExport.paiements.nomFeuille,
          titre: TypeDonneeExport.paiements.libelle,
          resumeFiltres: resumeFiltres,
          entetes: const ["Date", "Client", "Mode", "Montant (F)", "Encaissé par"],
          lignes: lignes,
          ligneTotal: [
            const CelluleTexte("TOTAL"),
            const CelluleTexte(""),
            const CelluleTexte(""),
            CelluleNombre(totalPaye),
            const CelluleTexte(""),
          ],
        ),
      );
    }

    if (filtres.types.contains(TypeDonneeExport.inventaires)) {
      final sessions = await (_base.select(_base.sessionsDInventaire)
            ..where((t) => t.boutiqueId.equals(boutiqueId)))
          .get();
      final lignes = <List<CelluleExport>>[];
      for (final s in sessions) {
        if (!_dansPeriode(s.creeLe, filtres) || !okPersonne(s.utilisateurId)) {
          continue;
        }
        lignes.add([
          CelluleDate(s.creeLe),
          CelluleTexte(nomUtil[s.utilisateurId] ?? ""),
          CelluleTexte(s.statut.libelle),
        ]);
      }
      feuilles.add(
        FeuilleExport(
          nom: TypeDonneeExport.inventaires.nomFeuille,
          titre: TypeDonneeExport.inventaires.libelle,
          resumeFiltres: resumeFiltres,
          entetes: const ["Date", "Auteur", "Statut"],
          lignes: lignes,
          ligneTotal: [
            const CelluleTexte("TOTAL"),
            CelluleNombre(lignes.length),
            const CelluleTexte(""),
          ],
        ),
      );
    }

    return Succes<List<FeuilleExport>>(feuilles);
  }
}

final fournisseurLecteurDonneesExport = Provider<LecteurDonneesExport>((ref) {
  return LecteurDonneesExport(ref.watch(fournisseurBaseLocale));
});
