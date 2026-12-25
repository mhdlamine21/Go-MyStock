import "dart:typed_data";

import "package:crypto/crypto.dart";

// pbkdf2 avec hmac sha-256 (rfc 8018), implemente en dart pur pour rester testable partout
// NOTE: la longueur derivee est plafonnee a un bloc de 32 octets, assez pour une empreinte
abstract final class Pbkdf2 {
  static const int LONGUEUR_BLOC = 32;

  static Uint8List deriver({
    required Uint8List motDePasse,
    required Uint8List sel,
    required int iterations,
  }) {
    if (iterations < 1) {
      throw ArgumentError("au moins une iteration");
    }
    final hmac = Hmac(sha256, motDePasse);
    final premierMessage = Uint8List(sel.length + 4)
      ..setRange(0, sel.length, sel)
      ..[sel.length + 3] = 1;

    var u = Uint8List.fromList(hmac.convert(premierMessage).bytes);
    final resultat = Uint8List.fromList(u);
    for (var i = 1; i < iterations; i++) {
      u = Uint8List.fromList(hmac.convert(u).bytes);
      for (var j = 0; j < LONGUEUR_BLOC; j++) {
        resultat[j] ^= u[j];
      }
    }
    return resultat;
  }

  // comparaison en temps constant pour ne pas reveler la position de la premiere difference
  static bool sontEgaux(Uint8List premier, Uint8List second) {
    if (premier.length != second.length) {
      return false;
    }
    var difference = 0;
    for (var i = 0; i < premier.length; i++) {
      difference |= premier[i] ^ second[i];
    }
    return difference == 0;
  }
}
