import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/tableau_de_bord/domaine/entites/tableau_de_bord.dart";
import "package:go_mystock/fonctionnalites/tableau_de_bord/presentation/libelles_de_taches.dart";
import "package:go_mystock/noyau/composants/pastille_statut.dart";

void main() {
  group("LibellesDeTaches", () {
    test("chaque type a un titre au singulier et au pluriel", () {
      for (final type in TypeDeTache.values) {
        final seul = LibellesDeTaches.titre(type, 1);
        final plusieurs = LibellesDeTaches.titre(type, 3);
        expect(seul, startsWith("1 "));
        expect(plusieurs, startsWith("3 "));
        expect(seul, isNot(plusieurs));
      }
    });

    test("les urgences sont graves, la peremption lointaine est une simple info", () {
      expect(LibellesDeTaches.gravite(TypeDeTache.lotsExpires), TypeDePastille.erreur);
      expect(LibellesDeTaches.gravite(TypeDeTache.stockBas), TypeDePastille.avertissement);
      expect(LibellesDeTaches.gravite(TypeDeTache.peremptionLointaine), TypeDePastille.info);
    });

    test("chaque type a un mot d'urgence", () {
      expect(LibellesDeTaches.urgence(TypeDeTache.ruptures), "Urgent");
      expect(LibellesDeTaches.urgence(TypeDeTache.stockBas), "À surveiller");
      expect(LibellesDeTaches.urgence(TypeDeTache.peremptionLointaine), "À prévoir");
    });
  });
}
