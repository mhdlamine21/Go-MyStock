import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/rapports/domaine/entites/periode_de_rapport.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";

void main() {
  final aujourdhui = DateCalendaire(2026, 10, 22);

  test("aujourd'hui couvre le jour courant seulement", () {
    expect(PeriodeDeRapport.aujourdhui.debut(aujourdhui), DateTime.utc(2026, 10, 22));
    expect(PeriodeDeRapport.aujourdhui.fin(aujourdhui), DateTime.utc(2026, 10, 23));
  });

  test("sept jours comptent aujourd'hui", () {
    expect(PeriodeDeRapport.septJours.debut(aujourdhui), DateTime.utc(2026, 10, 16));
  });

  test("trente jours traversent un changement de mois", () {
    expect(PeriodeDeRapport.trenteJours.debut(aujourdhui), DateTime.utc(2026, 9, 23));
  });

  test("la fin passe au mois suivant en fin de mois", () {
    expect(
      PeriodeDeRapport.aujourdhui.fin(DateCalendaire(2026, 10, 31)),
      DateTime.utc(2026, 11, 1),
    );
  });
}
