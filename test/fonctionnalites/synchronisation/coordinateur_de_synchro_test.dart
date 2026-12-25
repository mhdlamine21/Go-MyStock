import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/expediteur_de_file.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/receveur_de_catalogue.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/receveur_de_journal.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/bilan_de_coordination.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/bilan_de_synchro.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/erreurs_de_telechargement.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/lot_de_catalogue.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/page_de_journal.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/services/coordinateur_de_synchro.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/resultat.dart";

class ExpediteurScripte implements ExpediteurDeFile {
  ExpediteurScripte(this.raison);

  RaisonDArret raison;
  int appels = 0;

  // appele pendant l'envoi : sert a simuler un declenchement qui arrive en cours de passe
  Future<void> Function()? pendant;

  @override
  Future<BilanDeSynchro> synchroniser() async {
    appels += 1;
    final action = pendant;
    if (action != null && appels == 1) {
      await action();
    }
    return BilanDeSynchro(envoyees: 1, refusees: 0, raisonDArret: raison);
  }
}

class ReceveurScripte implements ReceveurDeCatalogue {
  ReceveurScripte({this.erreur});

  final TelechargementRefuse? erreur;
  int appels = 0;

  @override
  Future<Resultat<BilanDeTelechargement>> executer({
    required String boutiqueId,
    required Role role,
  }) async {
    appels += 1;
    final echec = erreur;
    if (echec != null) {
      return Echec<BilanDeTelechargement>(echec);
    }
    return const Succes<BilanDeTelechargement>(
      BilanDeTelechargement(
        produitsAppliques: 2,
        declinaisonsAppliquees: 2,
        nombreDePages: 1,
        nombreDeCodesEnDouble: 0,
      ),
    );
  }
}

class ReceveurDeJournalScripte implements ReceveurDeJournal {
  ReceveurDeJournalScripte({this.erreur});

  final ConnexionExpiree? erreur;
  int appels = 0;

  @override
  Future<Resultat<BilanDuJournal>> executer({
    required String boutiqueId,
    required Role role,
  }) async {
    appels += 1;
    final echec = erreur;
    if (echec != null) {
      return Echec<BilanDuJournal>(echec);
    }
    return const Succes<BilanDuJournal>(
      BilanDuJournal(
        lotsRecus: 1,
        coutsRecus: 1,
        mouvementsRecus: 3,
        ventesRecues: 1,
        documentsIllisibles: 0,
        nombreDePages: 4,
      ),
    );
  }
}

void main() {
  late HorlogeFixe horloge;
  late ExpediteurScripte expediteur;
  late ReceveurScripte receveur;
  late ReceveurDeJournalScripte journal;
  late CoordinateurDeSynchro coordinateur;

  setUp(() {
    horloge = HorlogeFixe(DateTime.utc(2026, 10, 25, 9));
    expediteur = ExpediteurScripte(RaisonDArret.terminee);
    receveur = ReceveurScripte();
    journal = ReceveurDeJournalScripte();
    coordinateur = CoordinateurDeSynchro(
      expediteur: expediteur,
      receveur: receveur,
      receveurDeJournal: journal,
      horloge: horloge,
    );
  });

  Future<BilanDeCoordination> lancer({bool estManuel = false}) {
    return coordinateur.synchroniser(
      boutiqueId: "boutique-1",
      role: Role.gerant,
      estManuel: estManuel,
    );
  }

  group("CoordinateurDeSynchro", () {
    test("envoie puis telecharge et se declare reussie", () async {
      final bilan = await lancer();
      expect(expediteur.appels, 1);
      expect(receveur.appels, 1);
      expect(bilan.estReussie, isTrue);
      expect(bilan.telechargement!.produitsAppliques, 2);
      expect(bilan.journal!.mouvementsRecus, 3);
    });

    test("hors ligne ou connexion expiree : on ne tente pas le telechargement", () async {
      expediteur.raison = RaisonDArret.horsLigne;
      final horsLigne = await lancer(estManuel: true);
      expect(horsLigne.estReussie, isFalse);
      expect(receveur.appels, 0);

      expediteur.raison = RaisonDArret.sessionExpiree;
      final expiree = await lancer(estManuel: true);
      expect(expiree.aBesoinDeReconnexion, isTrue);
      expect(receveur.appels, 0);
    });

    test("serveur indisponible a l'envoi : le telechargement est tente quand meme", () async {
      expediteur.raison = RaisonDArret.serveurIndisponible;
      final bilan = await lancer();
      expect(receveur.appels, 1);
      expect(bilan.estReussie, isFalse);
    });

    test("une erreur de telechargement rend le bilan non reussi avec son erreur", () async {
      coordinateur = CoordinateurDeSynchro(
        expediteur: expediteur,
        receveur: ReceveurScripte(erreur: const TelechargementRefuse("droit retire")),
        receveurDeJournal: journal,
        horloge: horloge,
      );
      final bilan = await lancer();
      expect(bilan.estReussie, isFalse);
      expect(bilan.erreurDeTelechargement!.code, "telechargement_refuse");
      expect(journal.appels, 0);
    });

    test("deux declenchements automatiques rapproches sont regroupes", () async {
      await lancer();
      horloge.avancer(const Duration(seconds: 5));
      final seconde = await lancer();
      expect(seconde.estIgnoree, isTrue);
      expect(expediteur.appels, 1);

      horloge.avancer(const Duration(seconds: 15));
      await lancer();
      expect(expediteur.appels, 2);
    });

    test("le bouton manuel passe toujours, meme juste apres une passe", () async {
      await lancer();
      await lancer(estManuel: true);
      expect(expediteur.appels, 2);
    });

    test("un declenchement pendant une passe en provoque une seule de plus", () async {
      expediteur.pendant = () async {
        await lancer(estManuel: true);
        await lancer(estManuel: true);
      };
      final bilan = await lancer();
      expect(bilan.estIgnoree, isFalse);
      expect(expediteur.appels, 2);
      expect(coordinateur.estEnCours, isFalse);
    });
  });
}
