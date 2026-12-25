import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/importation/domaine/services/lecteur_de_csv.dart";

void main() {
  group("LecteurDeCsv", () {
    test("lit un fichier excel francais separe par des points-virgules", () {
      final lignes = LecteurDeCsv.lire("nom;prix\r\nLait;3500\r\nSucre;700\r\n");
      expect(lignes, [
        ["nom", "prix"],
        ["Lait", "3500"],
        ["Sucre", "700"],
      ]);
    });

    test("detecte la virgule et la tabulation", () {
      expect(LecteurDeCsv.lire("nom,prix\nLait,3500").last, ["Lait", "3500"]);
      expect(LecteurDeCsv.lire("nom\tprix\nLait\t3500").last, ["Lait", "3500"]);
    });

    test("ignore le bom et les lignes vides", () {
      final lignes = LecteurDeCsv.lire("﻿nom;prix\n\n;\nLait;3500\n");
      expect(lignes, [
        ["nom", "prix"],
        ["Lait", "3500"],
      ]);
    });

    test("garde les separateurs et les guillemets dans une cellule entre guillemets", () {
      final lignes = LecteurDeCsv.lire('nom;prix\n"Lait; entier ""bio""";3500');
      expect(lignes.last, ['Lait; entier "bio"', "3500"]);
    });

    test("un fichier vide ne donne aucune ligne", () {
      expect(LecteurDeCsv.lire(""), isEmpty);
    });
  });
}
