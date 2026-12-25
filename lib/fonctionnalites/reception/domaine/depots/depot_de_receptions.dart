import "package:go_mystock/fonctionnalites/reception/domaine/entites/reception.dart";

abstract interface class DepotDeReceptions {
  // ecrit lots, couts, mouvements et operation de synchro en une seule transaction
  // rejouer la meme reception ne change rien
  Future<void> enregistrerReception(Reception reception);
}
