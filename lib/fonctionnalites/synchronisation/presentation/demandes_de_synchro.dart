import "package:flutter_riverpod/flutter_riverpod.dart";

// les ecrans signalent « il y a du nouveau a envoyer » sans connaitre le reseau
// seul le declencheur de l'application ecoute : les tests des ecrans n'ouvrent ni base ni reseau
class DemandesDeSynchro extends Notifier<int> {
  @override
  int build() {
    return 0;
  }

  void demander() {
    state = state + 1;
  }
}

final fournisseurDemandesDeSynchro = NotifierProvider<DemandesDeSynchro, int>(
  DemandesDeSynchro.new,
);
