import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/noyau/types/date_calendaire.dart";

void main() {
  group("DateCalendaire", () {
    test("compte les jours entre deux dates d'un meme mois", () {
      final debut = DateCalendaire(2026, 10, 17);
      final fin = DateCalendaire(2026, 10, 24);
      expect(debut.joursJusqua(fin), 7);
      expect(fin.joursJusqua(debut), -7);
    });

    test("compte les jours a travers un changement d'annee", () {
      expect(DateCalendaire(2026, 12, 25).joursJusqua(DateCalendaire(2027, 1, 3)), 9);
    });

    test("gere les annees bissextiles", () {
      expect(DateCalendaire(2028, 2, 28).joursJusqua(DateCalendaire(2028, 3, 1)), 2);
      expect(DateCalendaire(2027, 2, 28).joursJusqua(DateCalendaire(2027, 3, 1)), 1);
    });

    test("refuse une date qui n'existe pas", () {
      expect(() => DateCalendaire(2026, 2, 30), throwsArgumentError);
      expect(() => DateCalendaire(2026, 13, 1), throwsArgumentError);
      expect(() => DateCalendaire(2027, 2, 29), throwsArgumentError);
    });

    test("ajoute des jours", () {
      expect(DateCalendaire(2026, 10, 30).ajouterJours(3), DateCalendaire(2026, 11, 2));
      expect(DateCalendaire(2026, 1, 1).ajouterJours(-1), DateCalendaire(2025, 12, 31));
    });

    test("analyse le format AAAA-MM-JJ", () {
      final resultat = DateCalendaire.analyser("2026-11-05");
      expect(resultat.estSucces, isTrue);
      expect(resultat.valeurOuNull, DateCalendaire(2026, 11, 5));
    });

    test("rejette un texte mal forme ou une date inexistante", () {
      expect(DateCalendaire.analyser("05/11/2026").estEchec, isTrue);
      expect(DateCalendaire.analyser("2026-02-30").estEchec, isTrue);
      expect(DateCalendaire.analyser("").estEchec, isTrue);
      expect(DateCalendaire.analyser("2026-02-30").erreurOuNull?.code, "date_invalide");
    });

    test("formate en iso et en francais", () {
      final date = DateCalendaire(2027, 1, 3);
      expect(date.formaterIso(), "2027-01-03");
      expect(date.formaterFrancais(), "03/01/2027");
    });

    test("compare les dates", () {
      expect(DateCalendaire(2026, 1, 1).estAvant(DateCalendaire(2026, 1, 2)), isTrue);
      expect(DateCalendaire(2026, 1, 2).estApres(DateCalendaire(2026, 1, 1)), isTrue);
      expect(DateCalendaire(2026, 1, 1).estAvant(DateCalendaire(2026, 1, 1)), isFalse);
    });

    test("construit une date a partir d'un instant en ignorant l'heure", () {
      final date = DateCalendaire.depuis(DateTime.utc(2026, 10, 17, 23, 59));
      expect(date, DateCalendaire(2026, 10, 17));
    });
  });
}
