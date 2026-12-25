import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/passerelle_serveur.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/operation_en_attente.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/reponse_du_serveur.dart";

// repond selon un scenario : une reponse par operation, acceptee par defaut
class PasserelleDeTest implements PasserelleServeur {
  final Map<String, ReponseDuServeur> reponses = {};
  final List<String> envois = [];
  bool doitLeverUneException = false;

  @override
  Future<ReponseDuServeur> envoyer(OperationEnAttente operation) async {
    envois.add(operation.id);
    if (doitLeverUneException) {
      throw Exception("reseau coupe");
    }
    return reponses[operation.id] ?? const OperationAcceptee();
  }
}

class ReseauDeTest implements EtatDuReseau {
  bool estConnecte = true;

  @override
  Future<bool> estEnLigne() async => estConnecte;
}
