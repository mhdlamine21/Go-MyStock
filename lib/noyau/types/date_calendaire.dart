import "package:meta/meta.dart";

import "package:go_mystock/noyau/types/erreur_metier.dart";
import "package:go_mystock/noyau/types/resultat.dart";

// date sans heure, utilisee pour les dates de peremption
@immutable
final class DateCalendaire implements Comparable<DateCalendaire> {
  const DateCalendaire._(this.annee, this.mois, this.jour);

  factory DateCalendaire(int annee, int mois, int jour) {
    if (!_estCalendaireValide(annee, mois, jour)) {
      throw ArgumentError("date calendaire invalide : $annee-$mois-$jour");
    }
    return DateCalendaire._(annee, mois, jour);
  }

  // NOTE: le senegal est en utc sans heure d'ete, le jour local est donc le jour utc
  factory DateCalendaire.depuis(DateTime instant) {
    return DateCalendaire._(instant.year, instant.month, instant.day);
  }

  final int annee;
  final int mois;
  final int jour;

  // format attendu : AAAA-MM-JJ
  static Resultat<DateCalendaire> analyser(String texte) {
    final correspondance = RegExp(r"^(\d{4})-(\d{2})-(\d{2})$").firstMatch(texte.trim());
    if (correspondance == null) {
      return const Echec<DateCalendaire>(DateInvalide("format attendu : AAAA-MM-JJ"));
    }
    final annee = int.parse(correspondance.group(1)!);
    final mois = int.parse(correspondance.group(2)!);
    final jour = int.parse(correspondance.group(3)!);
    if (!_estCalendaireValide(annee, mois, jour)) {
      return const Echec<DateCalendaire>(DateInvalide("cette date n'existe pas"));
    }
    return Succes<DateCalendaire>(DateCalendaire._(annee, mois, jour));
  }

  static bool _estCalendaireValide(int annee, int mois, int jour) {
    final verification = DateTime.utc(annee, mois, jour);
    return verification.year == annee && verification.month == mois && verification.day == jour;
  }

  DateTime get _enUtc => DateTime.utc(annee, mois, jour);

  // nombre de jours pour aller de cette date a l'autre, negatif si l'autre est avant
  int joursJusqua(DateCalendaire autre) {
    return autre._enUtc.difference(_enUtc).inDays;
  }

  DateCalendaire ajouterJours(int nombreDeJours) {
    return DateCalendaire.depuis(_enUtc.add(Duration(days: nombreDeJours)));
  }

  bool estAvant(DateCalendaire autre) => compareTo(autre) < 0;

  bool estApres(DateCalendaire autre) => compareTo(autre) > 0;

  String formaterIso() {
    final anneeSurQuatreChiffres = annee.toString().padLeft(4, "0");
    final moisSurDeuxChiffres = mois.toString().padLeft(2, "0");
    final jourSurDeuxChiffres = jour.toString().padLeft(2, "0");
    return "$anneeSurQuatreChiffres-$moisSurDeuxChiffres-$jourSurDeuxChiffres";
  }

  // exemple : 03/01/2027
  String formaterFrancais() {
    final moisSurDeuxChiffres = mois.toString().padLeft(2, "0");
    final jourSurDeuxChiffres = jour.toString().padLeft(2, "0");
    return "$jourSurDeuxChiffres/$moisSurDeuxChiffres/${annee.toString().padLeft(4, "0")}";
  }

  @override
  int compareTo(DateCalendaire autre) => _enUtc.compareTo(autre._enUtc);

  @override
  bool operator ==(Object autre) {
    return autre is DateCalendaire &&
        autre.annee == annee &&
        autre.mois == mois &&
        autre.jour == jour;
  }

  @override
  int get hashCode => Object.hash(annee, mois, jour);

  @override
  String toString() => formaterIso();
}
