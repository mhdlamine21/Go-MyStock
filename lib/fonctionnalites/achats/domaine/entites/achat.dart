import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/stock/domaine/services/calculateur_de_cout.dart";
import "package:go_mystock/noyau/types/erreur_metier.dart";
import "package:go_mystock/noyau/types/montant.dart";

enum ModeDeReglementAchat { paye, credit }

@immutable
final class Fournisseur {
  const Fournisseur({
    required this.id,
    required this.boutiqueId,
    required this.nom,
    required this.telephone,
  });

  final String id;
  final String boutiqueId;
  final String nom;
  final String telephone;
}

@immutable
final class LigneDAchat {
  const LigneDAchat({
    required this.declinaisonId,
    required this.numeroDeLot,
    required this.coutTotal,
    required this.quantiteRecue,
    this.perteFreinte = 0,
    this.diviseurDePrix = 1,
    this.datePeremption,
  });

  final String declinaisonId;
  final String numeroDeLot;
  final Montant coutTotal;
  // en unites de base (pieces ou grammes)
  final int quantiteRecue;
  final int perteFreinte;
  // 1 pour une piece, 1000 pour un prix au kilo avec quantite en grammes
  final int diviseurDePrix;
  final String? datePeremption;

  int get quantiteNet => quantiteRecue - perteFreinte;

  // reutilise le calculateur de cout officiel du projet (cout par piece ou par kilo)
  Montant get coutUnitaireNet {
    return Montant(
      CalculateurDeCout.coutParUniteDeVente(
        coutTotal: coutTotal.francs,
        quantiteRecue: quantiteNet,
        diviseur: diviseurDePrix,
      ),
    );
  }
}

@immutable
final class EntreeCoutLot {
  const EntreeCoutLot({
    required this.lotId,
    required this.declinaisonId,
    required this.numeroDeLot,
    required this.quantiteStockable,
    required this.coutUnitaire,
    this.datePeremption,
  });

  final String lotId;
  final String declinaisonId;
  final String numeroDeLot;
  final int quantiteStockable;
  // correspond directement a la table CoutsLots existante (cout par unite de vente)
  final Montant coutUnitaire;
  final String? datePeremption;
}

@immutable
final class EntreeHistoriquePrixAchat {
  const EntreeHistoriquePrixAchat({
    required this.declinaisonId,
    required this.fournisseurId,
    required this.coutUnitaire,
    required this.dateAchat,
  });

  final String declinaisonId;
  final String fournisseurId;
  final Montant coutUnitaire;
  final DateTime dateAchat;
}

@immutable
final class AchatEnregistre {
  const AchatEnregistre({
    required this.id,
    required this.boutiqueId,
    required this.fournisseur,
    required this.lotsCrees,
    required this.historiquePrix,
    required this.totalAchat,
    required this.detteFournisseur,
    required this.modeDeReglement,
    required this.dateAchat,
  });

  final String id;
  final String boutiqueId;
  final Fournisseur fournisseur;
  final List<EntreeCoutLot> lotsCrees;
  final List<EntreeHistoriquePrixAchat> historiquePrix;
  final Montant totalAchat;
  final Montant detteFournisseur;
  final ModeDeReglementAchat modeDeReglement;
  final DateTime dateAchat;
}

final class AchatInvalide extends ErreurMetier {
  const AchatInvalide(String message) : super("achat_invalide", message);
}
