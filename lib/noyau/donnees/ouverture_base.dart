import "package:drift/drift.dart";
import "package:drift_flutter/drift_flutter.dart";

// NOTE: le chiffrement de la base (sqlcipher) est une option reportee, voir les decisions
QueryExecutor ouvrirBaseLocale() {
  return driftDatabase(
    name: "go_mystock",
    native: DriftNativeOptions(
      // les cles etrangeres doivent etre actives des l'ouverture, hors transaction
      setup: (base) => base.execute("PRAGMA foreign_keys = ON"),
    ),
    web: DriftWebOptions(
      sqlite3Wasm: Uri.parse("sqlite3.wasm"),
      driftWorker: Uri.parse("drift_worker.js"),
    ),
  );
}
