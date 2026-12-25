import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/authentification/domaine/entites/erreurs_d_authentification.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/pin.dart";

void main() {
  group("Pin", () {
    test("accepte 4 a 6 chiffres", () {
      for (final valeur in ["2580", "13579", "908172"]) {
        expect(Pin.creer(valeur).estSucces, isTrue, reason: valeur);
      }
    });

    test("refuse une mauvaise longueur ou des caracteres non numeriques", () {
      for (final valeur in ["", "123", "1234567", "25a0", "25 80", "-2580"]) {
        expect(Pin.creer(valeur).erreurOuNull, isA<PinInvalide>(), reason: valeur);
      }
    });

    test("refuse les codes trop simples", () {
      for (final valeur in ["0000", "7777", "1234", "4321", "56789", "987654"]) {
        expect(Pin.creer(valeur).erreurOuNull, isA<PinTropFaible>(), reason: valeur);
      }
    });

    test("n'expose pas les chiffres dans toString", () {
      final pin = Pin.creer("2580").valeurOuNull!;
      expect(pin.toString(), isNot(contains("2580")));
    });
  });
}
