import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";

void main() {
  group("Horloge", () {
    test("l'horloge fixe donne toujours le meme instant puis avance a la demande", () {
      final horloge = HorlogeFixe(DateTime.utc(2026, 10, 17, 8));
      expect(horloge.maintenant(), DateTime.utc(2026, 10, 17, 8));
      horloge.avancer(const Duration(hours: 20));
      expect(horloge.aujourdhui(), DateCalendaire(2026, 10, 18));
    });

    test("l'horloge corrigee applique le decalage mesure contre le serveur", () {
      final source = HorlogeFixe(DateTime.utc(2026, 10, 17, 23, 30));
      final horloge = HorlogeCorrigee(source: source, decalage: const Duration(hours: 1));
      expect(horloge.aujourdhui(), DateCalendaire(2026, 10, 18));
    });

    test("calcule le decalage entre l'heure du serveur et celle du telephone", () {
      final decalage = HorlogeCorrigee.calculerDecalage(
        heureServeur: DateTime.utc(2026, 10, 17, 12, 0),
        heureLocale: DateTime.utc(2026, 10, 17, 11, 50),
      );
      expect(decalage, const Duration(minutes: 10));
    });

    test("signale une horloge suspecte au-dela de la tolerance", () {
      final source = HorlogeFixe(DateTime.utc(2026, 10, 17));
      final horlogeProche = HorlogeCorrigee(source: source, decalage: const Duration(minutes: 4));
      final horlogeLoin = HorlogeCorrigee(source: source, decalage: const Duration(minutes: 6));
      final horlogeEnArriere = HorlogeCorrigee(source: source, decalage: const Duration(days: -2));
      expect(horlogeProche.estSuspecte(), isFalse);
      expect(horlogeLoin.estSuspecte(), isTrue);
      expect(horlogeEnArriere.estSuspecte(), isTrue);
    });

    test("l'horloge systeme retourne un instant en utc", () {
      expect(HorlogeSysteme().maintenant().isUtc, isTrue);
    });
  });
}
