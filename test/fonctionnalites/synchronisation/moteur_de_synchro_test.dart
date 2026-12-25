import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/fonctionnalites/stock/donnees/depot_de_stock_local.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/bilan_de_synchro.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/reponse_du_serveur.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/services/moteur_de_synchro.dart";
import "package:go_mystock/fonctionnalites/synchronisation/donnees/file_d_attente_locale.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/temps/horloge.dart";

import "../../aide_base_en_memoire.dart";
import "../../aides/passerelle_factice.dart";

void main() {
  late BaseLocale base;
  late HorlogeFixe horloge;
  late DepotDeStockLocal depot;
  late FileDAttenteLocale file;
  late PasserelleDeTest passerelle;
  late ReseauDeTest reseau;
  late MoteurDeSynchro moteur;

  Future<void> creerOperation(String id, int secondes) async {
    horloge.avancer(Duration(seconds: secondes));
    await depot.enregistrerOperation(
      operationId: id,
      mouvements: [
        creerMouvement(
          id: "m-$id",
          operationId: id,
          type: TypeDeMouvement.reception,
          variation: 1,
          lotId: "A",
        ),
      ],
    );
  }

  setUp(() async {
    base = creerBaseEnMemoire();
    await preparerCatalogue(base);
    await ajouterLot(base, id: "A");
    horloge = HorlogeFixe(DateTime.utc(2026, 10, 18, 8));
    depot = DepotDeStockLocal(base, horloge);
    file = FileDAttenteLocale(base);
    passerelle = PasserelleDeTest();
    reseau = ReseauDeTest();
    moteur = MoteurDeSynchro(
      file: file,
      passerelle: passerelle,
      reseau: reseau,
      horloge: horloge,
    );
  });

  tearDown(() async {
    await base.close();
  });

  group("MoteurDeSynchro", () {
    test("envoie dans l'ordre de creation et vide la file", () async {
      await creerOperation("op-1", 0);
      await creerOperation("op-2", 1);
      await creerOperation("op-3", 1);

      final bilan = await moteur.synchroniser();
      expect(passerelle.envois, ["op-1", "op-2", "op-3"]);
      expect(bilan.envoyees, 3);
      expect(bilan.estComplete, isTrue);
      expect(await file.nombreEnAttente(), 0);
    });

    test("hors ligne : n'envoie rien et garde la file intacte", () async {
      await creerOperation("op-1", 0);
      reseau.estConnecte = false;

      final bilan = await moteur.synchroniser();
      expect(bilan.raisonDArret, RaisonDArret.horsLigne);
      expect(passerelle.envois, isEmpty);
      expect(await file.nombreEnAttente(), 1);
    });

    test("serveur indisponible : compte l'echec, programme un delai et s'arrete", () async {
      await creerOperation("op-1", 0);
      await creerOperation("op-2", 1);
      passerelle.reponses["op-1"] = const ServeurIndisponible("timeout");

      final bilan = await moteur.synchroniser();
      expect(bilan.raisonDArret, RaisonDArret.serveurIndisponible);
      expect(bilan.echecs, 1);
      // op-2 n'est pas tentee pendant cette passe
      expect(passerelle.envois, ["op-1"]);

      // le delai de 30 s n'est pas ecoule : op-1 est sautee, op-2 repart
      final tropTot = await moteur.synchroniser();
      expect(tropTot.envoyees, 1);
      expect(passerelle.envois, ["op-1", "op-2"]);
      expect(await file.nombreEnAttente(), 1);
    });

    test("apres le delai, l'operation en echec repart puis la suite", () async {
      await creerOperation("op-1", 0);
      await creerOperation("op-2", 1);
      passerelle.reponses["op-1"] = const ServeurIndisponible("timeout");
      await moteur.synchroniser();

      passerelle.reponses.clear();
      horloge.avancer(const Duration(seconds: 31));
      final bilan = await moteur.synchroniser();
      expect(bilan.envoyees, 2);
      expect(await file.nombreEnAttente(), 0);
    });

    test("trois indisponibilites de suite bloquent l'operation", () async {
      await creerOperation("op-1", 0);
      passerelle.reponses["op-1"] = const ServeurIndisponible("timeout");

      await moteur.synchroniser();
      horloge.avancer(const Duration(minutes: 1));
      await moteur.synchroniser();
      horloge.avancer(const Duration(minutes: 5));
      await moteur.synchroniser();

      final bloquees = await file.operationsBloquees();
      expect(bloquees.single.id, "op-1");
      expect(bloquees.single.tentatives, 3);
    });

    test("un refus du serveur bloque tout de suite sans bloquer les suivantes", () async {
      await creerOperation("op-1", 0);
      await creerOperation("op-2", 1);
      passerelle.reponses["op-1"] = const OperationRefusee(
        code: "permission_refusee",
        message: "ce role ne peut pas vendre",
      );

      final bilan = await moteur.synchroniser();
      expect(bilan.refusees, 1);
      expect(bilan.envoyees, 1);
      expect(bilan.estComplete, isTrue);
      final bloquees = await file.operationsBloquees();
      expect(bloquees.single.id, "op-1");
      expect(bloquees.single.derniereErreur, contains("permission_refusee"));
    });

    test("une operation deja recue par le serveur est terminee, sans doublon", () async {
      await creerOperation("op-1", 0);
      passerelle.reponses["op-1"] = const OperationAcceptee(estDejaRecue: true);

      final bilan = await moteur.synchroniser();
      expect(bilan.envoyees, 1);
      expect(await file.nombreEnAttente(), 0);
    });

    test("une session expiree arrete sans compter d'echec", () async {
      await creerOperation("op-1", 0);
      passerelle.reponses["op-1"] = const SessionExpiree();

      final bilan = await moteur.synchroniser();
      expect(bilan.raisonDArret, RaisonDArret.sessionExpiree);
      expect(await file.nombreEnAttente(), 1);
      final operations = await file.prochainesOperations(
        maintenant: horloge.maintenant(),
        limite: 10,
      );
      expect(operations.single.tentatives, 0);
    });

    test("une exception de la passerelle est un serveur indisponible", () async {
      await creerOperation("op-1", 0);
      passerelle.doitLeverUneException = true;

      final bilan = await moteur.synchroniser();
      expect(bilan.raisonDArret, RaisonDArret.serveurIndisponible);
      expect(await file.nombreEnAttente(), 1);
    });

    test("deux synchronisations en meme temps : la seconde ne fait rien", () async {
      await creerOperation("op-1", 0);
      final premiere = moteur.synchroniser();
      final seconde = await moteur.synchroniser();
      await premiere;
      expect(seconde.raisonDArret, RaisonDArret.dejaEnCours);
      expect(passerelle.envois, ["op-1"]);
    });

    test("traite plus d'operations que la taille d'un lot", () async {
      for (var i = 0; i < 120; i++) {
        await creerOperation("op-$i", 1);
      }
      final bilan = await moteur.synchroniser();
      expect(bilan.envoyees, 120);
      expect(passerelle.envois.length, 120);
    });

    test("l'etat affiche les operations en attente et bloquees", () async {
      await creerOperation("op-1", 0);
      await creerOperation("op-2", 1);
      passerelle.reponses["op-1"] = const OperationRefusee(code: "x", message: "refus");
      await moteur.synchroniser();
      passerelle.reponses.clear();
      await creerOperation("op-3", 1);

      final etat = await moteur.etat();
      expect(etat.nombreEnAttente, 1);
      expect(etat.nombreBloquees, 1);
      expect(etat.aBesoinDuGerant, isTrue);
      expect(etat.estAJour, isFalse);
    });
  });
}
