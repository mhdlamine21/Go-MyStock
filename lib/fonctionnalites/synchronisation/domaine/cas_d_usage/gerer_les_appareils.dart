import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/passerelle_d_identite.dart";
import "package:go_mystock/noyau/securite/role.dart";

// reserve au gerant : le serveur refuse les autres roles, l'ecran ne fait que relayer
class GererLesAppareils {
  GererLesAppareils(this._passerelle);

  final PasserelleDIdentite _passerelle;

  Future<CodeDEnrolement> inviter(Role role) {
    return _passerelle.creerUnCode(role);
  }

  Future<List<AppareilDeLaBoutique>> lister() {
    return _passerelle.lister();
  }

  Future<void> revoquer(String appareilId) {
    return _passerelle.revoquer(appareilId);
  }
}
