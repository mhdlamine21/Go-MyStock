import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/credit/domaine/cas_d_usage/gerer_le_credit.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";
import "package:go_mystock/noyau/types/montant.dart";

@immutable
final class EtatPaiementLigne {
  const EtatPaiementLigne({
    required this.ligne,
    required this.montantPayeInitial,
    required this.montantPayeTotal,
    required this.statut,
  });

  final LigneDeVente ligne;
  final Montant montantPayeInitial;
  final Montant montantPayeTotal;

  // "Payée", "En partie" ou "À crédit"
  final String statut;

  Montant get resteAPayer {
    final reste = ligne.totalLigne.francs - montantPayeTotal.francs;
    if (reste < 0) {
      return Montant.zero;
    }
    return Montant(reste);
  }
}

@immutable
final class ResultatRepartitionDette {
  const ResultatRepartitionDette({
    required this.lignes,
    required this.totalPaye,
    required this.resteAPayer,
  });

  final List<EtatPaiementLigne> lignes;
  final Montant totalPaye;
  final Montant resteAPayer;
}

// Quand un client revient payer plus tard, on ne modifie jamais les anciennes lignes en base.
// On prend simplement le total de ses paiements ulterieurs et on le repartit dans l'ordre
// sur les articles qui n'etaient pas encore soldes.
abstract final class RepartitionPaiementsDette {
  static ResultatRepartitionDette calculer({
    required List<LigneDeVente> lignes,
    required Montant totalVente,
    required Montant montantRecuInitial,
    required Montant paiementsUlterieurs,
  }) {
    var budget = paiementsUlterieurs.francs;
    if (budget < 0) {
      budget = 0;
    }

    final resultat = <EtatPaiementLigne>[];
    for (final ligne in lignes) {
      final totalLigne = ligne.totalLigne.francs;
      var dejaPaye = ligne.paye.francs;
      if (dejaPaye > totalLigne) {
        dejaPaye = totalLigne;
      }
      var manque = totalLigne - dejaPaye;
      if (manque < 0) {
        manque = 0;
      }
      var ajout = 0;
      if (budget > 0 && manque > 0) {
        if (budget >= manque) {
          ajout = manque;
        } else {
          ajout = budget;
        }
        budget -= ajout;
      }
      final payeFinal = dejaPaye + ajout;
      String statut;
      if (payeFinal >= totalLigne) {
        statut = "Payée";
      } else if (payeFinal > 0) {
        statut = "En partie";
      } else {
        statut = "À crédit";
      }
      resultat.add(
        EtatPaiementLigne(
          ligne: ligne,
          montantPayeInitial: Montant(dejaPaye),
          montantPayeTotal: Montant(payeFinal),
          statut: statut,
        ),
      );
    }

    var totalPaye = montantRecuInitial.francs + paiementsUlterieurs.francs;
    if (totalPaye > totalVente.francs) {
      totalPaye = totalVente.francs;
    }
    var reste = totalVente.francs - totalPaye;
    if (reste < 0) {
      reste = 0;
    }
    return ResultatRepartitionDette(
      lignes: resultat,
      totalPaye: Montant(totalPaye),
      resteAPayer: Montant(reste),
    );
  }

  static String messageRappelWhatsApp({
    required String nomClient,
    required String nomBoutique,
    required Montant resteAPayer,
    DateTime? echeance,
  }) {
    final tampon = StringBuffer();
    tampon.write("Bonjour $nomClient, ");
    tampon.write(
      "petit rappel amical de la part de $nomBoutique : "
      "il reste ${resteAPayer.formater()} à régler sur votre compte Lebalma",
    );
    if (echeance != null) {
      final date = DateCalendaire.depuis(echeance).formaterFrancais();
      tampon.write(" (échéance le $date)");
    }
    tampon.write(". Merci pour votre confiance.");
    return tampon.toString();
  }

  static String lienWhatsApp(String telephone) {
    final local = GererLeCredit.normaliserTelephone(telephone);
    if (local.length == 9) {
      return "https://wa.me/221$local";
    }
    return "https://wa.me/$local";
  }
}
