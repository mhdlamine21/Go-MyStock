import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/expediteur_de_file.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/receveur_de_catalogue.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/receveur_de_journal.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/bilan_de_synchro.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/erreurs_de_telechargement.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/lot_de_catalogue.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/operation_en_attente.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/page_de_journal.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/services/coordinateur_de_synchro.dart";
import "package:go_mystock/fonctionnalites/synchronisation/presentation/controleur_de_la_synchro_auto.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/securite/session_de_travail.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/resultat.dart";

import "../../aide_base_en_memoire.dart";

class ExpediteurScripte implements ExpediteurDeFile {
  RaisonDArret raison = RaisonDArret.terminee;
  int refusees = 0;
  int appels = 0;

  @override
  Future<BilanDeSynchro> synchroniser() async {
    appels += 1;
    return BilanDeSynchro(envoyees: 1, refusees: refusees, raisonDArret: raison);
  }
}

class ReceveurScripte implements ReceveurDeCatalogue {
  bool doitEchouer = false;

  @override
  Future<Resultat<BilanDeTelechargement>> executer({
    required String boutiqueId,
    required Role role,
  }) async {
    if (doitEchouer) {
      return const Echec<BilanDeTelechargement>(ServeurInjoignable("coupure"));
    }
    return const Succes<BilanDeTelechargement>(
      BilanDeTelechargement(
        produitsAppliques: 0,
        declinaisonsAppliquees: 0,
        nombreDePages: 1,
        nombreDeCodesEnDouble: 0,
      ),
    );
  }
}

class ReceveurDeJournalScripte implements ReceveurDeJournal {
  bool doitEchouer = false;

  @override
  Future<Resultat<BilanDuJournal>> executer({
    required String boutiqueId,
    required Role role,
  }) async {
    if (doitEchouer) {
      return const Echec<BilanDuJournal>(ServeurInjoignable("coupure"));
    }
    return const Succes<BilanDuJournal>(
      BilanDuJournal(
        lotsRecus: 0,
        coutsRecus: 0,
        mouvementsRecus: 0,
        ventesRecues: 0,
        documentsIllisibles: 0,
        nombreDePages: 1,
      ),
    );
  }
}

void main() {
  late BaseLocale base;
  late ProviderContainer conteneur;
  late ExpediteurScripte expediteur;
  late ReceveurScripte receveur;
  late ReceveurDeJournalScripte journal;
  late HorlogeFixe horloge;

  Future<void> mettreEnFile(String id) {
    return base.into(base.operationsEnAttente).insert(
          OperationsEnAttenteCompanion.insert(
            id: id,
            typeDOperation: TypeDOperation.vente,
            chargeJson: "{}",
            statut: StatutOperation.enAttente,
            creeLe: DateTime.utc(2026, 10, 25),
          ),
        );
  }

  ProviderContainer creerConteneur({required bool estActivee}) {
    final nouveau = ProviderContainer(
      overrides: [
        fournisseurBaseLocale.overrideWithValue(base),
        fournisseurHorloge.overrideWithValue(horloge),
        fournisseurSynchroActivee.overrideWithValue(estActivee),
        fournisseurCoordinateurDeSynchro.overrideWithValue(
          CoordinateurDeSynchro(
            expediteur: expediteur,
            receveur: receveur,
            receveurDeJournal: journal,
            horloge: horloge,
          ),
        ),
      ],
    );
    nouveau.read(fournisseurSession.notifier).ouvrir(
      const SessionDeTravail(
        utilisateurId: "utilisateur-1",
        nomAffiche: "Awa",
        role: Role.gerant,
        boutiqueId: BOUTIQUE_TEST,
        emplacementId: EMPLACEMENT_TEST,
      ),
    );
    addTearDown(nouveau.dispose);
    return nouveau;
  }

  ControleurDeLaSynchroAuto controleur() {
    return conteneur.read(fournisseurControleurDeLaSynchroAuto.notifier);
  }

  setUp(() async {
    base = creerBaseEnMemoire();
    await preparerCatalogue(base);
    horloge = HorlogeFixe(DateTime.utc(2026, 10, 25, 9, 30));
    expediteur = ExpediteurScripte();
    receveur = ReceveurScripte();
    journal = ReceveurDeJournalScripte();
    conteneur = creerConteneur(estActivee: true);
  });

  tearDown(() async {
    await base.close();
  });

  group("ControleurDeLaSynchroAuto", () {
    test("une passe reussie vide la file affichee et note l'heure", () async {
      await mettreEnFile("op-1");
      await controleur().declencher();
      final etat = conteneur.read(fournisseurControleurDeLaSynchroAuto);
      expect(etat.estEnCours, isFalse);
      expect(etat.message, isNull);
      expect(etat.derniereReussiteLe, DateTime.utc(2026, 10, 25, 9, 30));
      expect(expediteur.appels, 1);
    });

    test("les compteurs disent combien d'operations attendent", () async {
      await mettreEnFile("op-1");
      await mettreEnFile("op-2");
      await controleur().rafraichirLesCompteurs();
      final etat = conteneur.read(fournisseurControleurDeLaSynchroAuto);
      expect(etat.nombreEnAttente, 2);
      expect(etat.estAJour, isFalse);
    });

    test("hors ligne : message honnete, aucune heure de reussite", () async {
      expediteur.raison = RaisonDArret.horsLigne;
      await controleur().declencher();
      final etat = conteneur.read(fournisseurControleurDeLaSynchroAuto);
      expect(etat.message, contains("Pas de connexion"));
      expect(etat.derniereReussiteLe, isNull);
    });

    test("connexion expiree : demande de se reconnecter", () async {
      expediteur.raison = RaisonDArret.sessionExpiree;
      await controleur().declencher();
      final etat = conteneur.read(fournisseurControleurDeLaSynchroAuto);
      expect(etat.aBesoinDeReconnexion, isTrue);
      expect(etat.message, contains("Reconnectez-vous"));
    });

    test("operations refusees : le message les compte", () async {
      expediteur.refusees = 2;
      await controleur().declencher();
      final etat = conteneur.read(fournisseurControleurDeLaSynchroAuto);
      expect(etat.message, contains("2 opération(s) refusée(s)"));
    });

    test("echec du telechargement : le catalogue est signale", () async {
      receveur.doitEchouer = true;
      await controleur().declencher();
      final etat = conteneur.read(fournisseurControleurDeLaSynchroAuto);
      expect(etat.message, contains("catalogue"));
    });

    test("echec du journal : les ventes des autres telephones sont signalees", () async {
      journal.doitEchouer = true;
      await controleur().declencher();
      final etat = conteneur.read(fournisseurControleurDeLaSynchroAuto);
      expect(etat.message, contains("autres téléphones"));
    });

    test("une passe reussie efface le message de la precedente", () async {
      expediteur.raison = RaisonDArret.horsLigne;
      await controleur().declencher(estManuel: true);
      expediteur.raison = RaisonDArret.terminee;
      await controleur().declencher(estManuel: true);
      expect(conteneur.read(fournisseurControleurDeLaSynchroAuto).message, isNull);
    });

    test("sans session, rien ne se passe", () async {
      conteneur.read(fournisseurSession.notifier).fermer();
      await controleur().declencher();
      expect(expediteur.appels, 0);
    });

    test("non activee : compte les operations, n'envoie rien, previent au clic manuel", () async {
      conteneur = creerConteneur(estActivee: false);
      await mettreEnFile("op-1");
      await controleur().declencher();
      var etat = conteneur.read(fournisseurControleurDeLaSynchroAuto);
      expect(etat.nombreEnAttente, 1);
      expect(etat.message, isNull);
      expect(expediteur.appels, 0);

      await controleur().declencher(estManuel: true);
      etat = conteneur.read(fournisseurControleurDeLaSynchroAuto);
      expect(etat.message, contains("pas encore activée"));
      expect(expediteur.appels, 0);
    });
  });
}
