import "dart:convert";

import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/authentification/domaine/entites/credentiel.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/utilisateur.dart";
import "package:go_mystock/fonctionnalites/authentification/donnees/depot_d_utilisateurs_local.dart";
import "package:go_mystock/fonctionnalites/authentification/donnees/depot_de_credentiels_local.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/operation_en_attente.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";

import "../../aide_base_en_memoire.dart";
import "../../aides/depots_en_memoire.dart";

void main() {
  late BaseLocale base;
  late DepotDUtilisateursLocal depot;

  Utilisateur vendeur(String id, String nom) {
    return Utilisateur(
      id: id,
      boutiqueId: BOUTIQUE_TEST,
      nom: nom,
      role: Role.vendeur,
      estActif: true,
    );
  }

  Credentiel credentiel(String id) {
    return Credentiel(
      utilisateurId: id,
      sel: "aa",
      empreinte: "bb",
      iterations: 10000,
      echecsConsecutifs: 0,
    );
  }

  setUp(() async {
    base = creerBaseEnMemoire();
    await preparerCatalogue(base);
    depot = DepotDUtilisateursLocal(
      base,
      HorlogeFixe(DateTime.utc(2026, 10, 18, 9)),
      GenerateurSequentiel(),
    );
  });

  tearDown(() async {
    await base.close();
  });

  test("creer ecrit l'utilisateur et son credentiel", () async {
    await depot.creer(
      utilisateur: vendeur("u1", "Fatou"),
      credentiel: credentiel("u1"),
      creeLe: DateTime.utc(2026, 10, 22),
    );
    expect((await depot.trouver("u1"))?.nom, "Fatou");
    final credentiels = DepotDeCredentielsLocal(base, HorlogeFixe(DateTime.utc(2026, 10, 22)));
    expect(await credentiels.trouver("u1"), isNotNull);
  });

  test("creer est atomique : un credentiel invalide n'ecrit pas l'utilisateur", () async {
    await expectLater(
      depot.creer(
        utilisateur: vendeur("u2", "Ibou"),
        credentiel: credentiel("inconnu"),
        creeLe: DateTime.utc(2026, 10, 22),
      ),
      throwsA(anything),
    );
    expect(await depot.trouver("u2"), isNull);
  });

  test("listerTous rend aussi les comptes desactives, listerActifs non", () async {
    await depot.creer(
      utilisateur: vendeur("u1", "Fatou"),
      credentiel: credentiel("u1"),
      creeLe: DateTime.utc(2026, 10, 22),
    );
    await depot.creer(
      utilisateur: vendeur("u2", "Ibou"),
      credentiel: credentiel("u2"),
      creeLe: DateTime.utc(2026, 10, 22),
    );
    await depot.changerLeStatut(utilisateurId: "u2", estActif: false);

    expect(await depot.listerTous(BOUTIQUE_TEST), hasLength(2));
    final actifs = await depot.listerActifs(BOUTIQUE_TEST);
    expect(actifs.map((utilisateur) => utilisateur.nom).toList(), ["Fatou"]);
    expect((await depot.trouver("u2"))?.estActif, isFalse);
  });

  group("envoi au serveur", () {
    Future<List<Map<String, Object?>>> chargesEnAttente() async {
      final operations = await base.select(base.operationsEnAttente).get();
      return operations
          .where((operation) => operation.typeDOperation == TypeDOperation.utilisateur)
          .map((operation) => jsonDecode(operation.chargeJson) as Map<String, Object?>)
          .toList();
    }

    test("creer met le compte en file sans aucun element du code secret", () async {
      await depot.creer(
        utilisateur: vendeur("u1", "Fatou"),
        credentiel: credentiel("u1"),
        creeLe: DateTime.utc(2026, 10, 22),
      );
      final charges = await chargesEnAttente();
      expect(charges, hasLength(1));
      final compte = charges.single["utilisateur"]! as Map<String, Object?>;
      expect(compte["id"], "u1");
      expect(compte["role"], "vendeur");
      expect(compte["estActif"], true);
      expect(compte["modifieLe"], "2026-10-22T00:00:00.000Z");
      expect(
        compte.keys,
        unorderedEquals(["id", "boutiqueId", "nom", "role", "estActif", "modifieLe"]),
      );
    });

    test("desactiver met l'etat complet en file avec la date du changement", () async {
      await depot.creer(
        utilisateur: vendeur("u1", "Fatou"),
        credentiel: credentiel("u1"),
        creeLe: DateTime.utc(2026, 10, 22),
      );
      await depot.changerLeStatut(utilisateurId: "u1", estActif: false);
      final charges = await chargesEnAttente();
      expect(charges, hasLength(2));
      final compte = charges.last["utilisateur"]! as Map<String, Object?>;
      expect(compte["estActif"], false);
      expect(compte["modifieLe"], "2026-10-18T09:00:00.000Z");
    });
  });
}
