import "package:meta/meta.dart";

enum TypeDOperation {
  mouvementsDeStock,
  vente,
  reception,
  produit,
  annulationDeVente,
  utilisateur,
  parametres,
}

enum StatutOperation {
  enAttente,
  bloquee,
  envoyee,
  abandonnee,
}

// operation ecrite localement en meme temps que les donnees, a envoyer au serveur
// l'identifiant est l'identifiant d'idempotence : le serveur ignore un doublon
@immutable
final class OperationEnAttente {
  const OperationEnAttente({
    required this.id,
    required this.typeDOperation,
    required this.chargeJson,
    required this.statut,
    required this.tentatives,
    required this.creeLe,
    this.derniereErreur,
    this.prochainEssaiLe,
  });

  final String id;
  final TypeDOperation typeDOperation;
  final String chargeJson;
  final StatutOperation statut;
  final int tentatives;
  final DateTime creeLe;
  final String? derniereErreur;
  final DateTime? prochainEssaiLe;

  bool get estBloquee => statut == StatutOperation.bloquee;
}
