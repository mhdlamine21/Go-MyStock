import "package:connectivity_plus/connectivity_plus.dart";

import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/passerelle_serveur.dart";

// connectivity_plus dit si une interface reseau est active, pas si internet repond :
// une fausse connexion est rattrapee par les echecs de la passerelle
class EtatDuReseauConnectivite implements EtatDuReseau {
  EtatDuReseauConnectivite(this._connectivite);

  final Connectivity _connectivite;

  @override
  Future<bool> estEnLigne() async {
    final resultats = await _connectivite.checkConnectivity();
    return !resultats.every((resultat) => resultat == ConnectivityResult.none);
  }
}
