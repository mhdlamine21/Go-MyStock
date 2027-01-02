import "package:meta/meta.dart";

enum FrequenceDInventaire {
  jour("Chaque jour"),
  semaine("Chaque semaine"),
  mois("Chaque mois"),
  annee("Chaque année");

  const FrequenceDInventaire(this.libelle);

  final String libelle;
}

enum StatutDInventaire {
  enCours("En cours"),
  enAttenteValidation("À valider"),
  valide("Validé");

  const StatutDInventaire(this.libelle);

  final String libelle;
}

DateTime prochaineDateSelonFrequence(DateTime depuis, FrequenceDInventaire frequence) {
  final utc = depuis.toUtc();
  switch (frequence) {
    case FrequenceDInventaire.jour:
      return DateTime.utc(utc.year, utc.month, utc.day + 1, utc.hour, utc.minute);
    case FrequenceDInventaire.semaine:
      return DateTime.utc(utc.year, utc.month, utc.day + 7, utc.hour, utc.minute);
    case FrequenceDInventaire.mois:
      final moisSuivant = utc.month + 1;
      final annee = utc.year + ((moisSuivant - 1) ~/ 12);
      final mois = ((moisSuivant - 1) % 12) + 1;
      final dernierJour = DateTime.utc(annee, mois + 1, 0).day;
      var jour = utc.day;
      if (jour > dernierJour) {
        jour = dernierJour;
      }
      return DateTime.utc(annee, mois, jour, utc.hour, utc.minute);
    case FrequenceDInventaire.annee:
      final annee = utc.year + 1;
      final dernierJour = DateTime.utc(annee, utc.month + 1, 0).day;
      var jour = utc.day;
      if (jour > dernierJour) {
        jour = dernierJour;
      }
      return DateTime.utc(annee, utc.month, jour, utc.hour, utc.minute);
  }
}

@immutable
final class PlanningDInventaire {
  const PlanningDInventaire({
    required this.id,
    required this.titre,
    required this.frequence,
    required this.prochaineEcheance,
    required this.actif,
    this.assigneAId,
    this.assigneANom,
  });

  final String id;
  final String titre;
  final FrequenceDInventaire frequence;
  final DateTime prochaineEcheance;
  final bool actif;
  final String? assigneAId;
  final String? assigneANom;
}

@immutable
final class SaisieDeVerification {
  const SaisieDeVerification({
    required this.declinaisonId,
    required this.lotId,
    required this.attendu,
    required this.trouve,
    required this.conforme,
  });

  final String declinaisonId;
  final String lotId;
  final int attendu;
  final int trouve;
  final bool conforme;

  int get ecart => trouve - attendu;
}

@immutable
final class ResumeSessionDInventaire {
  const ResumeSessionDInventaire({
    required this.id,
    required this.creeLe,
    required this.personne,
    required this.statut,
    required this.produitsVerifies,
    required this.manquants,
    required this.enTrop,
    this.valideLe,
    this.validePar,
  });

  final String id;
  final DateTime creeLe;
  final String personne;
  final StatutDInventaire statut;
  final int produitsVerifies;
  final int manquants;
  final int enTrop;
  final DateTime? valideLe;
  final String? validePar;
}

abstract final class CalculInventaire {
  static ({int verifies, int manquants, int enTrop}) compter(
    List<SaisieDeVerification> lignes,
  ) {
    final produits = <String>{};
    var manquants = 0;
    var enTrop = 0;
    for (final ligne in lignes) {
      produits.add(ligne.declinaisonId);
      if (ligne.trouve < ligne.attendu) {
        manquants += 1;
      } else if (ligne.trouve > ligne.attendu) {
        enTrop += 1;
      }
    }
    return (verifies: produits.length, manquants: manquants, enTrop: enTrop);
  }
}
