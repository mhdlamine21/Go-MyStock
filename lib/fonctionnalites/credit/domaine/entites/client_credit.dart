import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/ventes/domaine/entites/mode_de_paiement.dart";
import "package:go_mystock/noyau/types/erreur_metier.dart";
import "package:go_mystock/noyau/types/montant.dart";

// le statut ne stocke jamais le solde : "soldee" est toujours calcule depuis les paiements
enum StatutDeDette { enCours, annulee }

@immutable
final class ClientCredit {
  const ClientCredit({
    required this.id,
    required this.boutiqueId,
    required this.nom,
    required this.telephone,
    required this.plafondCredit,
    required this.creeLe,
  });

  final String id;
  final String boutiqueId;
  final String nom;
  final String telephone;
  final Montant plafondCredit;
  final DateTime creeLe;
}

@immutable
final class PaiementDette {
  const PaiementDette({
    required this.id,
    required this.detteId,
    required this.montant,
    required this.modeDePaiement,
    required this.utilisateurId,
    required this.creeLe,
  });

  final String id;
  final String detteId;
  final Montant montant;
  final ModeDePaiement modeDePaiement;
  final String utilisateurId;
  final DateTime creeLe;
}

@immutable
final class Dette {
  const Dette({
    required this.id,
    required this.boutiqueId,
    required this.clientId,
    required this.montantInitial,
    required this.statut,
    required this.creeLe,
    this.venteId,
    this.echeance,
    this.motifAnnulation,
    this.annuleePar,
  });

  final String id;
  final String boutiqueId;
  final String clientId;
  final String? venteId;
  final Montant montantInitial;
  final DateTime? echeance;
  final StatutDeDette statut;
  final String? motifAnnulation;
  final String? annuleePar;
  final DateTime creeLe;
}

@immutable
final class ResumeDette {
  const ResumeDette({
    required this.dette,
    required this.client,
    required this.paiements,
  });

  final Dette dette;
  final ClientCredit client;
  final List<PaiementDette> paiements;

  Montant get montantPaye {
    var total = 0;
    for (final paiement in paiements) {
      total += paiement.montant.francs;
    }
    return Montant(total);
  }

  // le solde est toujours calcule dynamiquement, jamais stocke en base
  Montant get soldeRestant {
    if (dette.statut == StatutDeDette.annulee) {
      return const Montant(0);
    }
    final reste = dette.montantInitial.francs - montantPaye.francs;
    if (reste < 0) {
      return const Montant(0);
    }
    return Montant(reste);
  }

  bool get estSoldee {
    return dette.statut == StatutDeDette.enCours && soldeRestant.francs == 0;
  }

  bool estEnRetard(DateTime maintenant) {
    final echeance = dette.echeance;
    if (echeance == null || dette.statut == StatutDeDette.annulee || estSoldee) {
      return false;
    }
    return echeance.isBefore(maintenant);
  }
}

@immutable
final class ResumeClient {
  const ResumeClient({
    required this.client,
    required this.dettes,
    required this.maintenant,
  });

  final ClientCredit client;
  final List<ResumeDette> dettes;
  final DateTime maintenant;

  Montant get soldeTotal {
    var total = 0;
    for (final resume in dettes) {
      total += resume.soldeRestant.francs;
    }
    return Montant(total);
  }

  int get nombreDettesEnCours {
    var compteur = 0;
    for (final resume in dettes) {
      if (resume.soldeRestant.francs > 0) {
        compteur += 1;
      }
    }
    return compteur;
  }

  bool get aUneEcheanceDepassee {
    for (final resume in dettes) {
      if (resume.estEnRetard(maintenant)) {
        return true;
      }
    }
    return false;
  }
}

final class ClientCreditInvalide extends ErreurMetier {
  const ClientCreditInvalide(String message) : super("client_credit_invalide", message);
}

final class ClientCreditIntrouvable extends ErreurMetier {
  const ClientCreditIntrouvable() : super("client_credit_introuvable", "client introuvable");
}

final class DetteIntrouvable extends ErreurMetier {
  const DetteIntrouvable() : super("dette_introuvable", "dette introuvable");
}

final class PlafondCreditDepasse extends ErreurMetier {
  const PlafondCreditDepasse({required this.nouveauSolde, required this.plafond})
    : super(
        "plafond_credit_depasse",
        "plafond depasse : autorisation du gerant requise",
      );

  final Montant nouveauSolde;
  final Montant plafond;
}

final class MontantDetteInvalide extends ErreurMetier {
  const MontantDetteInvalide(String message) : super("montant_dette_invalide", message);
}

final class MontantPaiementInvalide extends ErreurMetier {
  const MontantPaiementInvalide(String message) : super("montant_paiement_invalide", message);
}

final class DetteDejaAnnulee extends ErreurMetier {
  const DetteDejaAnnulee() : super("dette_deja_annulee", "cette dette est deja annulee");
}

final class MotifAnnulationRequis extends ErreurMetier {
  const MotifAnnulationRequis()
    : super("motif_annulation_requis", "le motif d'annulation est obligatoire");
}
