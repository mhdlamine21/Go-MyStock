import "package:uuid/uuid.dart";

import "package:go_mystock/noyau/identifiants/generateur_d_identifiants.dart";

class GenerateurUuid implements GenerateurDIdentifiants {
  GenerateurUuid() : _uuid = const Uuid();

  final Uuid _uuid;

  @override
  String suivant() => _uuid.v4();
}
