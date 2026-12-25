import "dart:convert";
import "dart:typed_data";

import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/noyau/securite/pbkdf2.dart";

String versHexa(Uint8List octets) {
  return octets.map((octet) => octet.toRadixString(16).padLeft(2, "0")).join();
}

Uint8List texte(String valeur) => Uint8List.fromList(utf8.encode(valeur));

void main() {
  group("Pbkdf2", () {
    // vecteurs calcules avec hashlib.pbkdf2_hmac("sha256", ...) de python
    test("1 iteration", () {
      final resultat = Pbkdf2.deriver(
        motDePasse: texte("password"),
        sel: texte("salt"),
        iterations: 1,
      );
      expect(
        versHexa(resultat),
        "120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b",
      );
    });

    test("2 iterations", () {
      final resultat = Pbkdf2.deriver(
        motDePasse: texte("password"),
        sel: texte("salt"),
        iterations: 2,
      );
      expect(
        versHexa(resultat),
        "ae4d0c95af6b46d32d0adff928f06dd02a303f8ef3c251dfd6e2d85a95474c43",
      );
    });

    test("4096 iterations", () {
      final resultat = Pbkdf2.deriver(
        motDePasse: texte("password"),
        sel: texte("salt"),
        iterations: 4096,
      );
      expect(
        versHexa(resultat),
        "c5e478d59288c841aa530db6845c4c8d962893a001ce4e11a4963873aa98134a",
      );
    });

    test("refuse zero iteration", () {
      expect(
        () => Pbkdf2.deriver(motDePasse: texte("a"), sel: texte("b"), iterations: 0),
        throwsArgumentError,
      );
    });

    test("comparaison en temps constant", () {
      expect(Pbkdf2.sontEgaux(texte("abc"), texte("abc")), isTrue);
      expect(Pbkdf2.sontEgaux(texte("abc"), texte("abd")), isFalse);
      expect(Pbkdf2.sontEgaux(texte("abc"), texte("ab")), isFalse);
    });
  });
}
