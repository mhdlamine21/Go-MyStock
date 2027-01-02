import "package:meta/meta.dart";

import "package:go_mystock/noyau/types/montant.dart";

enum StatutLignePaiement { payee, enPartie, aCredit }

@immutable
final class LigneAEncaisser {
  const LigneAEncaisser({
    required this.declinaisonId,
    required this.libelle,
    required this.montantLigne,
  });

  final String declinaisonId;
  final String libelle;
  final Montant montantLigne;
}

@immutable
final class LigneRepartition {
  const LigneRepartition({
    required this.declinaisonId,
    required this.libelle,
    required this.montantLigne,
    required this.montantPaye,
    required this.statut,
  });

  final String declinaisonId;
  final String libelle;
  final Montant montantLigne;
  final Montant montantPaye;
  final StatutLignePaiement statut;

  Montant get resteAPayer {
    final reste = montantLigne.francs - montantPaye.francs;
    if (reste < 0) {
      return const Montant(0);
    }
    return Montant(reste);
  }
}

@immutable
final class CalculEncaissement {
  const CalculEncaissement({
    required this.total,
    required this.montantRecu,
    required this.monnaieARendre,
    required this.resteAPayer,
    required this.repartition,
  });

  final Montant total;
  final Montant montantRecu;
  final Montant monnaieARendre;
  final Montant resteAPayer;
  final List<LigneRepartition> repartition;

  bool get aUnResteAPayer => resteAPayer.francs > 0;
}

// repartit le montant recu entre les lignes du panier :
// les articles coches prioritaires sont payes en premier, puis les autres
abstract final class CalculateurEncaissementCredit {
  static CalculEncaissement calculer({
    required Montant total,
    required Montant montantRecu,
    required List<LigneAEncaisser> lignes,
    List<String> idsPrioritaires = const [],
  }) {
    var recu = montantRecu.francs;
    if (recu < 0) {
      recu = 0;
    }

    var monnaie = 0;
    var reste = 0;
    if (recu > total.francs) {
      monnaie = recu - total.francs;
    } else if (recu < total.francs) {
      reste = total.francs - recu;
    }

    // construit l'ordre de repartition : d'abord les ids coches dans leur ordre, puis le reste
    final ordre = <LigneAEncaisser>[];
    final dejaPris = <String>{};
    for (final id in idsPrioritaires) {
      for (final ligne in lignes) {
        if (ligne.declinaisonId == id && !dejaPris.contains(id)) {
          ordre.add(ligne);
          dejaPris.add(id);
        }
      }
    }
    for (final ligne in lignes) {
      if (!dejaPris.contains(ligne.declinaisonId)) {
        ordre.add(ligne);
      }
    }

    // repartition effective du montant recu (plafonne au total)
    var budget = recu;
    if (budget > total.francs) {
      budget = total.francs;
    }

    final payeParId = <String, int>{};
    for (final ligne in ordre) {
      final du = ligne.montantLigne.francs;
      var attribue = 0;
      if (budget >= du) {
        attribue = du;
      } else if (budget > 0) {
        attribue = budget;
      }
      budget -= attribue;
      payeParId[ligne.declinaisonId] = attribue;
    }

    // restitue la liste dans l'ordre d'origine du panier
    final repartition = <LigneRepartition>[];
    for (final ligne in lignes) {
      final paye = payeParId[ligne.declinaisonId] ?? 0;
      final du = ligne.montantLigne.francs;
      StatutLignePaiement statut;
      if (paye >= du) {
        statut = StatutLignePaiement.payee;
      } else if (paye > 0) {
        statut = StatutLignePaiement.enPartie;
      } else {
        statut = StatutLignePaiement.aCredit;
      }
      repartition.add(
        LigneRepartition(
          declinaisonId: ligne.declinaisonId,
          libelle: ligne.libelle,
          montantLigne: ligne.montantLigne,
          montantPaye: Montant(paye),
          statut: statut,
        ),
      );
    }

    return CalculEncaissement(
      total: total,
      montantRecu: Montant(recu),
      monnaieARendre: Montant(monnaie),
      resteAPayer: Montant(reste),
      repartition: repartition,
    );
  }
}
