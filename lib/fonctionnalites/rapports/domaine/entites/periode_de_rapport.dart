import "package:go_mystock/noyau/types/date_calendaire.dart";

enum PeriodeDeRapport {
  aujourdhui(1),
  septJours(7),
  trenteJours(30);

  const PeriodeDeRapport(this.nombreDeJours);

  final int nombreDeJours;

  // premier jour de la periode, aujourd'hui compris
  DateCalendaire premierJour(DateCalendaire aujourdhui) {
    return aujourdhui.ajouterJours(-(nombreDeJours - 1));
  }

  // NOTE: le senegal est en utc sans heure d'ete : le jour local commence a minuit utc
  DateTime debut(DateCalendaire aujourdhui) {
    final jour = premierJour(aujourdhui);
    return DateTime.utc(jour.annee, jour.mois, jour.jour);
  }

  // borne exclue : minuit qui suit aujourd'hui
  DateTime fin(DateCalendaire aujourdhui) {
    return DateTime.utc(
      aujourdhui.annee,
      aujourdhui.mois,
      aujourdhui.jour,
    ).add(const Duration(days: 1));
  }
}
