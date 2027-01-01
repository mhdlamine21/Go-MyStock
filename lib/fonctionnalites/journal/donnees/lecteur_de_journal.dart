import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/journal/domaine/entites/entree_de_journal.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/types/montant.dart";

// lecture reservee au gerant, construite depuis les tables existantes (aucune migration)
class LecteurDeJournal {
  LecteurDeJournal(this._base);

  final BaseLocale _base;

  Future<List<EntreeDeJournal>?> lire({
    required String boutiqueId,
    required Role role,
    FiltreDeJournal? filtre,
  }) async {
    if (role != Role.gerant) {
      return null;
    }

    final utilisateurs = await (_base.select(_base.utilisateurs)
          ..where((table) => table.boutiqueId.equals(boutiqueId)))
        .get();
    final nomsUtilisateurs = <String, String>{
      for (final utilisateur in utilisateurs) utilisateur.id: utilisateur.nom,
    };

    final produits = await (_base.select(_base.produits)
          ..where((table) => table.boutiqueId.equals(boutiqueId)))
        .get();
    final produitsParId = <String, LigneProduit>{
      for (final produit in produits) produit.id: produit,
    };

    final declinaisons = await _base.select(_base.declinaisons).get();
    final produitParDeclinaison = <String, LigneProduit>{};
    for (final declinaison in declinaisons) {
      final produit = produitsParId[declinaison.produitId];
      if (produit != null) {
        produitParDeclinaison[declinaison.id] = produit;
      }
    }

    final entrees = <EntreeDeJournal>[];

    // 1. produits ajoutes
    for (final produit in produits) {
      var detail = "Produit créé";
      final categorie = produit.categorie?.trim() ?? "";
      if (categorie.isNotEmpty) {
        detail = "Catégorie : $categorie";
      }
      final auteur = produit.creePar;
      var personne = "Non renseigné";
      if (auteur != null) {
        personne = nomsUtilisateurs[auteur] ?? "Inconnu";
      }
      entrees.add(
        EntreeDeJournal(
          id: "produit-${produit.id}",
          type: TypeDEntreeJournal.produitAjoute,
          horodatage: produit.creeLe,
          utilisateurId: auteur,
          personne: personne,
          libelle: produit.nom,
          detail: detail,
        ),
      );
    }

    // 2. changements de prix
    final historiques = await _base.select(_base.historiquePrix).get();
    for (final ligne in historiques) {
      final produit = produitParDeclinaison[ligne.declinaisonId];
      if (produit == null) {
        continue;
      }
      final ancien = Montant(ligne.ancienPrix).formater();
      final nouveau = Montant(ligne.nouveauPrix).formater();
      final auteur = ligne.modifiePar;
      var personne = "Non renseigné";
      if (auteur != null) {
        personne = nomsUtilisateurs[auteur] ?? "Inconnu";
      }
      entrees.add(
        EntreeDeJournal(
          id: "prix-${ligne.id}",
          type: TypeDEntreeJournal.prixChange,
          horodatage: ligne.modifieLe,
          utilisateurId: auteur,
          personne: personne,
          libelle: produit.nom,
          detail: "$ancien → $nouveau",
        ),
      );
    }

    // 3. entrees de stock et 4. pertes / casses / dons
    final mouvements = await (_base.select(_base.mouvementsDeStock)
          ..where((table) => table.boutiqueId.equals(boutiqueId)))
        .get();
    for (final mouvement in mouvements) {
      final produit = produitParDeclinaison[mouvement.declinaisonId];
      var nomProduit = "Produit";
      var unite = UniteDeBase.piece;
      if (produit != null) {
        nomProduit = produit.nom;
        unite = produit.uniteDeBase;
      }
      final personne = nomsUtilisateurs[mouvement.utilisateurId] ?? "Inconnu";
      final quantite = _formaterQuantite(mouvement.variation.abs(), unite);
      if (mouvement.typeDeMouvement == TypeDeMouvement.reception) {
        var detail = "+$quantite";
        final motif = mouvement.motif?.trim() ?? "";
        if (motif.isNotEmpty) {
          detail = "$detail · $motif";
        }
        entrees.add(
          EntreeDeJournal(
            id: "entree-${mouvement.id}",
            type: TypeDEntreeJournal.entreeDeStock,
            horodatage: mouvement.horodatage,
            utilisateurId: mouvement.utilisateurId,
            personne: personne,
            libelle: nomProduit,
            detail: detail,
          ),
        );
      } else if (_estPerte(mouvement.typeDeMouvement)) {
        var detail = "${_libellePerte(mouvement.typeDeMouvement)} · $quantite";
        final motif = mouvement.motif?.trim() ?? "";
        if (motif.isNotEmpty) {
          detail = "$detail · $motif";
        }
        entrees.add(
          EntreeDeJournal(
            id: "perte-${mouvement.id}",
            type: TypeDEntreeJournal.perte,
            horodatage: mouvement.horodatage,
            utilisateurId: mouvement.utilisateurId,
            personne: personne,
            libelle: nomProduit,
            detail: detail,
          ),
        );
      }
    }

    // 5. ventes
    final ventes = await (_base.select(_base.ventes)
          ..where((table) => table.boutiqueId.equals(boutiqueId)))
        .get();
    for (final vente in ventes) {
      final personne = nomsUtilisateurs[vente.utilisateurId] ?? "Inconnu";
      var libelle = "Vente";
      if (vente.statut == StatutDeVente.annulee) {
        libelle = "Vente annulée";
      }
      var detail = Montant(vente.total).formater();
      final client = vente.clientNom?.trim() ?? "";
      if (client.isNotEmpty) {
        detail = "$detail · $client";
      }
      entrees.add(
        EntreeDeJournal(
          id: "vente-${vente.id}",
          type: TypeDEntreeJournal.vente,
          horodatage: vente.creeLe,
          utilisateurId: vente.utilisateurId,
          personne: personne,
          libelle: libelle,
          detail: detail,
        ),
      );
    }

    // 6. paiements de dettes
    final clients = await (_base.select(_base.clients)
          ..where((table) => table.boutiqueId.equals(boutiqueId)))
        .get();
    final nomsClients = <String, String>{
      for (final client in clients) client.id: client.nom,
    };
    final dettes = await (_base.select(_base.dettes)
          ..where((table) => table.boutiqueId.equals(boutiqueId)))
        .get();
    final clientParDette = <String, String>{
      for (final dette in dettes) dette.id: nomsClients[dette.clientId] ?? "Client",
    };
    final paiements = await _base.select(_base.paiementsDette).get();
    for (final paiement in paiements) {
      final nomClient = clientParDette[paiement.detteId];
      if (nomClient == null) {
        continue;
      }
      final personne = nomsUtilisateurs[paiement.utilisateurId] ?? "Inconnu";
      entrees.add(
        EntreeDeJournal(
          id: "paiement-${paiement.id}",
          type: TypeDEntreeJournal.paiement,
          horodatage: paiement.creeLe,
          utilisateurId: paiement.utilisateurId,
          personne: personne,
          libelle: nomClient,
          detail: Montant(paiement.montant).formater(),
        ),
      );
    }

    return FiltreJournal.filtrer(entrees, filtre ?? const FiltreDeJournal());
  }

  Future<List<PersonneDuJournal>> listerPersonnes({
    required String boutiqueId,
    required Role role,
  }) async {
    if (role != Role.gerant) {
      return [];
    }
    final utilisateurs = await (_base.select(_base.utilisateurs)
          ..where((table) => table.boutiqueId.equals(boutiqueId)))
        .get();
    final personnes = [
      for (final utilisateur in utilisateurs)
        PersonneDuJournal(id: utilisateur.id, nom: utilisateur.nom),
    ];
    personnes.sort((a, b) => a.nom.toLowerCase().compareTo(b.nom.toLowerCase()));
    return personnes;
  }

  bool _estPerte(TypeDeMouvement type) {
    return type == TypeDeMouvement.perte ||
        type == TypeDeMouvement.casse ||
        type == TypeDeMouvement.don;
  }

  String _libellePerte(TypeDeMouvement type) {
    switch (type) {
      case TypeDeMouvement.perte:
        return "Perte";
      case TypeDeMouvement.casse:
        return "Casse";
      case TypeDeMouvement.don:
        return "Don";
      default:
        return "Sortie";
    }
  }

  String _formaterQuantite(int unites, UniteDeBase unite) {
    if (unite == UniteDeBase.piece) {
      if (unites > 1) {
        return "$unites pièces";
      }
      return "$unites pièce";
    }
    if (unites < unite.diviseurDePrix) {
      return "$unites ${unite.petitSymbole}";
    }
    final valeur = unites / unite.diviseurDePrix;
    var texte = valeur.toStringAsFixed(3);
    while (texte.endsWith("0")) {
      texte = texte.substring(0, texte.length - 1);
    }
    if (texte.endsWith(".")) {
      texte = texte.substring(0, texte.length - 1);
    }
    return "${texte.replaceAll(".", ",")} ${unite.uniteDePrix.symbole}";
  }
}
