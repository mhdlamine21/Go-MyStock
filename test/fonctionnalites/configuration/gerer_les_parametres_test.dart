import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/configuration/domaine/cas_d_usage/gerer_les_parametres.dart";
import "package:go_mystock/fonctionnalites/configuration/domaine/entites/erreurs_de_configuration.dart";
import "package:go_mystock/fonctionnalites/configuration/donnees/depot_de_parametres_local.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/operation_en_attente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/erreurs_de_vente.dart";
import "package:go_mystock/noyau/constantes.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";

import "../../aide_base_en_memoire.dart";
import "../../aides/depots_en_memoire.dart";

void main() {
  late BaseLocale base;
  late DepotDeParametresLocal depot;
  late GererLesParametres cas;

  setUp(() async {
    base = creerBaseEnMemoire();
    await preparerCatalogue(base);
    depot = DepotDeParametresLocal(base, GenerateurSequentiel());
    cas = GererLesParametres(
      depotDeParametres: depot,
      horloge: HorlogeFixe(DateTime.utc(2026, 10, 24, 9)),
    );
  });

  tearDown(() async {
    await base.close();
  });

  Future<String?> enregistrer({
    Role role = Role.gerant,
    String nom = "Chez Awa",
    int minutes = 10,
    String boutiqueId = BOUTIQUE_TEST,
  }) async {
    final resultat = await cas.enregistrer(
      boutiqueId: boutiqueId,
      role: role,
      nomDeBoutique: nom,
      delaiEnMinutes: minutes,
    );
    return resultat.erreurOuNull?.code;
  }

  group("GererLesParametres", () {
    test("sans reglage enregistre, la boutique a le delai par defaut", () async {
      final parametres = await cas.lire(BOUTIQUE_TEST);
      expect(parametres!.delaiDInactivite, DELAI_INACTIVITE_PAR_DEFAUT);
      expect(parametres.nomDeBoutique, "Boutique test");
    });

    test("changer le nom met une operation parametres en attente, sans le delai", () async {
      await enregistrer(nom: "Chez Awa", minutes: 15);
      final operations = await base.select(base.operationsEnAttente).get();
      expect(operations.single.typeDOperation, TypeDOperation.parametres);
      expect(operations.single.chargeJson, contains("Chez Awa"));
      expect(operations.single.chargeJson, isNot(contains("15")));
    });

    test("une boutique inconnue n'a pas de parametres", () async {
      expect(await cas.lire("inconnue"), isNull);
    });

    test("le gerant change le nom et le delai, relus ensuite", () async {
      expect(await enregistrer(nom: "  Chez Awa ", minutes: 15), isNull);
      final parametres = await cas.lire(BOUTIQUE_TEST);
      expect(parametres!.nomDeBoutique, "Chez Awa");
      expect(parametres.delaiDInactivite, const Duration(minutes: 15));
    });

    test("enregistrer deux fois remplace le reglage", () async {
      await enregistrer(minutes: 15);
      await enregistrer(minutes: 2);
      final parametres = await cas.lire(BOUTIQUE_TEST);
      expect(parametres!.delaiEnMinutes, 2);
      final lignes = await base.select(base.reglagesDeBoutique).get();
      expect(lignes, hasLength(1));
    });

    test("le vendeur et le magasinier ne changent rien", () async {
      for (final role in [Role.vendeur, Role.magasinier]) {
        expect(await enregistrer(role: role), "permission_refusee");
      }
      final parametres = await cas.lire(BOUTIQUE_TEST);
      expect(parametres!.nomDeBoutique, "Boutique test");
    });

    test("un nom vide ou trop long est refuse", () async {
      expect(await enregistrer(nom: "   "), "parametres_invalides");
      final tropLong = "a" * (LONGUEUR_NOM_DE_BOUTIQUE_MAXIMUM + 1);
      expect(await enregistrer(nom: tropLong), "parametres_invalides");
    });

    test("un delai hors des choix proposes est refuse", () async {
      expect(await enregistrer(minutes: 1), "parametres_invalides");
      expect(await enregistrer(minutes: 0), "parametres_invalides");
      expect(await enregistrer(minutes: 600), "parametres_invalides");
    });

    test("une boutique inconnue est refusee sans rien ecrire", () async {
      expect(await enregistrer(boutiqueId: "inconnue"), "parametres_invalides");
      expect(await base.select(base.reglagesDeBoutique).get(), isEmpty);
    });

    test("les erreurs portent les bons types", () async {
      final refus = await cas.enregistrer(
        boutiqueId: BOUTIQUE_TEST,
        role: Role.vendeur,
        nomDeBoutique: "X",
        delaiEnMinutes: 5,
      );
      expect(refus.erreurOuNull, isA<PermissionRefusee>());
      final invalide = await cas.enregistrer(
        boutiqueId: BOUTIQUE_TEST,
        role: Role.gerant,
        nomDeBoutique: "",
        delaiEnMinutes: 5,
      );
      expect(invalide.erreurOuNull, isA<ParametresInvalides>());
    });
  });
}
