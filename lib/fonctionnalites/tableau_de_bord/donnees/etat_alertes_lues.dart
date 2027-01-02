import "dart:convert";
import "dart:io";

import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:path_provider/path_provider.dart";

// conserve localement les alertes deja lues (sans changer le schema SQLite)
// si un lot s'aggrave (ex. J-30 -> J-7 -> expire), sa cle change et il redevient non lu
class ControleurAlertesLues extends StateNotifier<Set<String>> {
  ControleurAlertesLues() : super(const <String>{}) {
    _charger();
  }

  Future<File?> _fichier() async {
    try {
      final dossier = await getApplicationDocumentsDirectory();
      return File("${dossier.path}${Platform.pathSeparator}alertes_lues.json");
    } on Object {
      return null;
    }
  }

  Future<void> _charger() async {
    final fichier = await _fichier();
    if (fichier == null || !await fichier.exists()) {
      return;
    }
    try {
      final brut = await fichier.readAsString();
      final decode = jsonDecode(brut);
      if (decode is List) {
        state = {
          for (final element in decode)
            if (element is String) element,
        };
      }
    } on Object {
      // ignore un fichier local abime
    }
  }

  Future<void> _sauvegarder() async {
    final fichier = await _fichier();
    if (fichier == null) {
      return;
    }
    try {
      await fichier.writeAsString(jsonEncode(state.toList()));
    } on Object {
      // ignore hors systeme de fichiers
    }
  }

  Future<void> marquerLue(String cle) async {
    if (state.contains(cle)) {
      return;
    }
    state = {...state, cle};
    await _sauvegarder();
  }

  Future<void> toutMarquerLu(Iterable<String> cles) async {
    final prochain = {...state, ...cles};
    if (prochain.length == state.length) {
      return;
    }
    state = prochain;
    await _sauvegarder();
  }
}

final fournisseurAlertesLues =
    StateNotifierProvider<ControleurAlertesLues, Set<String>>(
  (_) => ControleurAlertesLues(),
);
