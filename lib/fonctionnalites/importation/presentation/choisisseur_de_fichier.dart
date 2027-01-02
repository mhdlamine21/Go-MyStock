import "dart:convert";

import "package:file_picker/file_picker.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/noyau/securite/garde_verrouillage.dart";

// rend le texte du fichier choisi, ou null si la personne annule
typedef ChoisisseurDeFichier = Future<String?> Function();

Future<String?> choisirUnFichierCsv() async {
  final choix = await GardeVerrouillage.executer(
    () => FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ["csv", "txt"],
      withData: true,
    ),
  );
  if (choix == null || choix.files.isEmpty) {
    return null;
  }
  final octets = choix.files.first.bytes;
  if (octets == null) {
    return null;
  }
  return utf8.decode(octets, allowMalformed: true);
}

final fournisseurChoisisseurDeFichier = Provider<ChoisisseurDeFichier>((ref) {
  return choisirUnFichierCsv;
});
