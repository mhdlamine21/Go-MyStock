import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/expediteur_de_file.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/file_d_attente.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/passerelle_serveur.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/bilan_de_synchro.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/operation_en_attente.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/reponse_du_serveur.dart";
import "package:go_mystock/noyau/constantes.dart";
import "package:go_mystock/noyau/temps/horloge.dart";

// envoie la file de la plus ancienne a la plus recente, par petits lots reprenables
// une operation en attente de son delai de reessai est sautee, le serveur ne depend pas de l'ordre
// une operation a la fois : si le reseau coupe au milieu, rien n'est perdu ni duplique
// car chaque operation porte son identifiant d'idempotence
class MoteurDeSynchro implements ExpediteurDeFile {
  MoteurDeSynchro({
    required FileDAttente file,
    required PasserelleServeur passerelle,
    required EtatDuReseau reseau,
    required Horloge horloge,
  }) : _file = file,
       _passerelle = passerelle,
       _reseau = reseau,
       _horloge = horloge;

  final FileDAttente _file;
  final PasserelleServeur _passerelle;
  final EtatDuReseau _reseau;
  final Horloge _horloge;

  bool _estEnCours = false;

  Future<EtatDeSynchro> etat() async {
    final enAttente = await _file.nombreEnAttente();
    final bloquees = await _file.operationsBloquees();
    return EtatDeSynchro(nombreEnAttente: enAttente, nombreBloquees: bloquees.length);
  }

  @override
  Future<BilanDeSynchro> synchroniser() async {
    if (_estEnCours) {
      return const BilanDeSynchro(
        envoyees: 0,
        refusees: 0,
        raisonDArret: RaisonDArret.dejaEnCours,
      );
    }
    _estEnCours = true;
    try {
      return await _boucle();
    } finally {
      _estEnCours = false;
    }
  }

  Future<BilanDeSynchro> _boucle() async {
    var envoyees = 0;
    var refusees = 0;
    var echecs = 0;

    while (true) {
      if (!await _reseau.estEnLigne()) {
        return _bilan(envoyees, refusees, echecs, RaisonDArret.horsLigne);
      }
      final lot = await _file.prochainesOperations(
        maintenant: _horloge.maintenant(),
        limite: TAILLE_LOT_SYNCHRO,
      );
      if (lot.isEmpty) {
        return _bilan(envoyees, refusees, echecs, RaisonDArret.terminee);
      }

      for (final operation in lot) {
        final reponse = await _envoyer(operation);
        switch (reponse) {
          case OperationAcceptee():
            await _file.marquerEnvoyee(operation.id);
            envoyees += 1;
          case OperationRefusee(:final code, :final message):
            await _file.bloquer(operationId: operation.id, message: "$code : $message");
            refusees += 1;
          case ServeurIndisponible(:final message):
            await _file.enregistrerEchec(
              operationId: operation.id,
              message: message,
              maintenant: _horloge.maintenant(),
            );
            echecs += 1;
            // inutile d'insister sur les suivantes : la prochaine passe reprendra ici
            return _bilan(envoyees, refusees, echecs, RaisonDArret.serveurIndisponible);
          case SessionExpiree():
            return _bilan(envoyees, refusees, echecs, RaisonDArret.sessionExpiree);
        }
      }
    }
  }

  // une exception de la passerelle est traitee comme un serveur indisponible
  Future<ReponseDuServeur> _envoyer(OperationEnAttente operation) async {
    try {
      return await _passerelle.envoyer(operation);
    } on Exception catch (erreur) {
      return ServeurIndisponible("erreur technique : ${erreur.runtimeType}");
    }
  }

  BilanDeSynchro _bilan(int envoyees, int refusees, int echecs, RaisonDArret raison) {
    return BilanDeSynchro(
      envoyees: envoyees,
      refusees: refusees,
      echecs: echecs,
      raisonDArret: raison,
    );
  }
}
