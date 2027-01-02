import "package:drift/drift.dart";

import "package:go_mystock/noyau/donnees/tables/tables_authentification.dart";

// propre a l'appareil, comme le code : jamais envoyee
@DataClassName("LigneLongueurPin")
class LongueursDePin extends Table {
  TextColumn get utilisateurId => text().references(Utilisateurs, #id)();

  // le sel du code concerne : un nouveau code rend la ligne perimee
  TextColumn get sel => text()();
  IntColumn get longueur => integer()();
  BoolColumn get biometrieActivee => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {utilisateurId};

  @override
  List<String> get customConstraints => const [
    "FOREIGN KEY (utilisateur_id) REFERENCES utilisateurs (id)",
  ];
}
