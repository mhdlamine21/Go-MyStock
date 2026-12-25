import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/noyau/navigation/destination_principale.dart";

class NotifieurDeDestination extends Notifier<DestinationPrincipale> {
  @override
  DestinationPrincipale build() {
    return DestinationPrincipale.accueil;
  }

  void choisir(DestinationPrincipale destination) {
    state = destination;
  }
}

final fournisseurDestination =
    NotifierProvider<NotifieurDeDestination, DestinationPrincipale>(NotifieurDeDestination.new);
