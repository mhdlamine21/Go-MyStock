import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/authentification/domaine/entites/credentiel.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/utilisateur.dart";
import "package:go_mystock/fonctionnalites/authentification/donnees/depot_d_utilisateurs_local.dart";
import "package:go_mystock/fonctionnalites/configuration/donnees/depot_de_configuration_local.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";

import "../../aide_base_en_memoire.dart";
import "../../aides/depots_en_memoire.dart";

void main() {
  late BaseLocale base;
  late DepotDeConfigurationLocal depot;

  setUp(() {
    base = creerBaseEnMemoire();
    depot = DepotDeConfigurationLocal(base);
  });

  tearDown(() async {
    await base.close();
  });

  test("avant la configuration il n'y a ni boutique ni emplacement", () async {
    expect(await depot.boutiqueLocale(), isNull);
    expect(await depot.emplacementPrincipal("boutique-x"), isNull);
  });

  test("initialiser ecrit boutique, emplacement, gerant et credentiel ensemble", () async {
    const gerant = Utilisateur(
      id: "gerant-1",
      boutiqueId: "boutique-1",
      nom: "Awa",
      role: Role.gerant,
      estActif: true,
    );
    const credentiel = Credentiel(
      utilisateurId: "gerant-1",
      sel: "aa",
      empreinte: "bb",
      iterations: 10000,
      echecsConsecutifs: 0,
    );
    await depot.initialiser(
      boutiqueId: "boutique-1",
      nomDeBoutique: "Chez Awa",
      emplacementId: "emplacement-1",
      nomDEmplacement: "Boutique",
      gerant: gerant,
      credentiel: credentiel,
      creeLe: DateTime.utc(2026, 10, 18),
    );

    expect(await depot.boutiqueLocale(), "boutique-1");
    expect(await depot.emplacementPrincipal("boutique-1"), "emplacement-1");
    final actifs = await DepotDUtilisateursLocal(
      base,
      HorlogeFixe(DateTime.utc(2026, 10, 18)),
      GenerateurSequentiel(),
    ).listerActifs("boutique-1");
    expect(actifs.map((utilisateur) => utilisateur.id), ["gerant-1"]);
    final credentiels = await base.select(base.credentielsLocaux).get();
    expect(credentiels, hasLength(1));
  });

  test("une erreur en cours d'ecriture n'en laisse aucune trace", () async {
    const gerant = Utilisateur(
      id: "gerant-1",
      boutiqueId: "boutique-1",
      nom: "Awa",
      role: Role.gerant,
      estActif: true,
    );
    // le credentiel vise un autre utilisateur : l'insertion echoue sur la cle etrangere
    const credentielOrphelin = Credentiel(
      utilisateurId: "inconnu",
      sel: "aa",
      empreinte: "bb",
      iterations: 10000,
      echecsConsecutifs: 0,
    );
    final tentative = depot.initialiser(
      boutiqueId: "boutique-1",
      nomDeBoutique: "Chez Awa",
      emplacementId: "emplacement-1",
      nomDEmplacement: "Boutique",
      gerant: gerant,
      credentiel: credentielOrphelin,
      creeLe: DateTime.utc(2026, 10, 18),
    );
    await expectLater(tentative, throwsA(anything));
    expect(await depot.boutiqueLocale(), isNull);
  });
}
