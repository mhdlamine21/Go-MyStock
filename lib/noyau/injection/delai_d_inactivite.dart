import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/noyau/constantes.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";

// le delai de la boutique, charge a chaque connexion
// le delai par defaut sert avant le chargement et en cas d'echec
class DelaiDInactivite extends Notifier<Duration> {
  @override
  Duration build() {
    return DELAI_INACTIVITE_PAR_DEFAUT;
  }

  Future<void> charger(String boutiqueId) async {
    try {
      final parametres = await ref.read(fournisseurGererLesParametres).lire(boutiqueId);
      if (parametres != null) {
        state = parametres.delaiDInactivite;
      }
    } on Exception {
      state = DELAI_INACTIVITE_PAR_DEFAUT;
    }
  }

  void definir(Duration delai) {
    state = delai;
  }
}

final fournisseurDelaiDInactivite = NotifierProvider<DelaiDInactivite, Duration>(
  DelaiDInactivite.new,
);
