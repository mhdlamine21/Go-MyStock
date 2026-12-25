import "dart:convert";
import "dart:math";
import "dart:typed_data";

import "package:go_mystock/noyau/constantes.dart";
import "package:go_mystock/noyau/securite/pbkdf2.dart";

class HacheurDePin {
  HacheurDePin({Random? hasard}) : _hasard = hasard ?? Random.secure();

  final Random _hasard;

  String genererSel() {
    final octets = Uint8List(LONGUEUR_SEL_OCTETS);
    for (var i = 0; i < octets.length; i++) {
      octets[i] = _hasard.nextInt(256);
    }
    return _versHexa(octets);
  }

  String hacher({required String chiffres, required String sel, required int iterations}) {
    final empreinte = Pbkdf2.deriver(
      motDePasse: Uint8List.fromList(utf8.encode(chiffres)),
      sel: _depuisHexa(sel),
      iterations: iterations,
    );
    return _versHexa(empreinte);
  }

  bool verifier({
    required String chiffres,
    required String sel,
    required int iterations,
    required String empreinteAttendue,
  }) {
    final calculee = hacher(chiffres: chiffres, sel: sel, iterations: iterations);
    return Pbkdf2.sontEgaux(_depuisHexa(calculee), _depuisHexa(empreinteAttendue));
  }

  String _versHexa(Uint8List octets) {
    final tampon = StringBuffer();
    for (final octet in octets) {
      tampon.write(octet.toRadixString(16).padLeft(2, "0"));
    }
    return tampon.toString();
  }

  Uint8List _depuisHexa(String hexa) {
    final octets = Uint8List(hexa.length ~/ 2);
    for (var i = 0; i < octets.length; i++) {
      octets[i] = int.parse(hexa.substring(i * 2, i * 2 + 2), radix: 16);
    }
    return octets;
  }
}
