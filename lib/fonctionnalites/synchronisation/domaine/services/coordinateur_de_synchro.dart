import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/expediteur_de_file.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/receveur_de_catalogue.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/receveur_de_journal.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/bilan_de_coordination.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/bilan_de_synchro.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";

// une passe complete : envoyer ce qui est local, puis recuperer le catalogue, puis le journal
// envoyer en premier garde les modifications de cet appareil avant de les comparer a celles recues
// une seule passe a la fois : un declenchement pendant une passe en demande une de plus, une seule
class CoordinateurDeSynchro {
  CoordinateurDeSynchro({
    required ExpediteurDeFile expediteur,
    required ReceveurDeCatalogue receveur,
    required ReceveurDeJournal receveurDeJournal,
    required Horloge horloge,
  }) : _expediteur = expediteur,
       _receveur = receveur,
       _receveurDeJournal = receveurDeJournal,
       _horloge = horloge;

  // les declenchements automatiques rapproches (ventes en rafale) sont regroupes
  static const Duration INTERVALLE_MINIMUM_AUTOMATIQUE = Duration(seconds: 15);

  final ExpediteurDeFile _expediteur;
  final ReceveurDeCatalogue _receveur;
  final ReceveurDeJournal _receveurDeJournal;
  final Horloge _horloge;

  bool _estEnCours = false;
  bool _passeDemandee = false;
  DateTime? _dernierDebut;

  bool get estEnCours => _estEnCours;

  Future<BilanDeCoordination> synchroniser({
    required String boutiqueId,
    required Role role,
    bool estManuel = false,
  }) async {
    if (_estEnCours) {
      // la passe en cours ne verra pas ce qui vient d'etre ecrit : on en refait une apres
      _passeDemandee = true;
      return const BilanDeCoordination.ignoree();
    }
    final maintenant = _horloge.maintenant();
    final dernier = _dernierDebut;
    if (!estManuel &&
        dernier != null &&
        maintenant.difference(dernier) < INTERVALLE_MINIMUM_AUTOMATIQUE) {
      return const BilanDeCoordination.ignoree();
    }
    _estEnCours = true;
    try {
      var bilan = await _unePasse(boutiqueId, role);
      if (_passeDemandee && !bilan.aBesoinDeReconnexion) {
        _passeDemandee = false;
        bilan = await _unePasse(boutiqueId, role);
      }
      return bilan;
    } finally {
      _passeDemandee = false;
      _estEnCours = false;
    }
  }

  Future<BilanDeCoordination> _unePasse(String boutiqueId, Role role) async {
    _dernierDebut = _horloge.maintenant();
    final envoi = await _expediteur.synchroniser();
    // hors ligne ou connexion expiree : telecharger echouerait de la meme facon
    if (envoi.raisonDArret == RaisonDArret.horsLigne ||
        envoi.raisonDArret == RaisonDArret.sessionExpiree) {
      return BilanDeCoordination(envoi: envoi);
    }
    final resultat = await _receveur.executer(boutiqueId: boutiqueId, role: role);
    // le journal se rattache au catalogue : sans lui, inutile de continuer
    if (resultat.erreurOuNull != null) {
      return BilanDeCoordination(envoi: envoi, erreurDeTelechargement: resultat.erreurOuNull);
    }
    final journal = await _receveurDeJournal.executer(boutiqueId: boutiqueId, role: role);
    return BilanDeCoordination(
      envoi: envoi,
      telechargement: resultat.valeurOuNull,
      journal: journal.valeurOuNull,
      erreurDeJournal: journal.erreurOuNull,
    );
  }
}
