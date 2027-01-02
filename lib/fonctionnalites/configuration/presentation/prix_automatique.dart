import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/noyau/injection/fournisseurs.dart";

// active par defaut : la caisse propose le prix souhaite des l'ajout au panier
class ReglagePrixAutomatique extends Notifier<bool> {
  @override
  bool build() {
    return true;
  }

  Future<void> charger(String boutiqueId) async {
    final parametres = await ref.read(fournisseurGererLesParametres).lire(boutiqueId);
    if (parametres != null) {
      state = parametres.remplirPrixAutomatiquement;
    }
  }

  void definir(bool actif) {
    state = actif;
  }
}

final fournisseurPrixAutomatique = NotifierProvider<ReglagePrixAutomatique, bool>(
  ReglagePrixAutomatique.new,
);
