import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/authentification/domaine/entites/credentiel.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/erreurs_d_authentification.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/utilisateur.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/services/hacheur_de_pin.dart";
import "package:go_mystock/fonctionnalites/configuration/domaine/cas_d_usage/configurer_boutique.dart";
import "package:go_mystock/fonctionnalites/configuration/domaine/depots/depot_de_configuration.dart";
import "package:go_mystock/fonctionnalites/configuration/domaine/entites/erreurs_de_configuration.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";

import "../../aides/depots_en_memoire.dart";

class DepotDeConfigurationEnMemoire implements DepotDeConfiguration {
  String? boutiqueId;
  Utilisateur? gerant;
  Credentiel? credentiel;
  String? nomEmplacement;
  String? emplacementIdEcrit;
  String? nomDeBoutiqueEcrit;

  @override
  Future<String?> boutiqueLocale() async => boutiqueId;

  @override
  Future<String?> emplacementPrincipal(String boutiqueId) async => "emplacement";

  @override
  Future<void> initialiser({
    required String boutiqueId,
    required String nomDeBoutique,
    required String emplacementId,
    required String nomDEmplacement,
    required Utilisateur gerant,
    required Credentiel credentiel,
    required DateTime creeLe,
  }) async {
    this.boutiqueId = boutiqueId;
    this.gerant = gerant;
    this.credentiel = credentiel;
    nomEmplacement = nomDEmplacement;
    emplacementIdEcrit = emplacementId;
    nomDeBoutiqueEcrit = nomDeBoutique;
  }
}

void main() {
  late DepotDeConfigurationEnMemoire depot;
  late HacheurDePin hacheur;
  late ConfigurerBoutique cas;

  setUp(() {
    depot = DepotDeConfigurationEnMemoire();
    hacheur = HacheurDePin();
    cas = ConfigurerBoutique(
      depotDeConfiguration: depot,
      hacheur: hacheur,
      generateur: GenerateurSequentiel(),
      horloge: HorlogeFixe(DateTime.utc(2026, 10, 18, 9)),
    );
  });

  group("ConfigurerBoutique", () {
    test("cree la boutique, un gerant actif et un code verifiable", () async {
      final resultat = await cas.executer(
        nomDeBoutique: "  Chez Awa ",
        nomDuGerant: "Awa Diop",
        pin: "4827",
      );
      final gerant = resultat.valeurOuNull;
      expect(gerant?.role, Role.gerant);
      expect(gerant?.nom, "Awa Diop");
      expect(gerant?.estActif, isTrue);
      expect(depot.nomEmplacement, ConfigurerBoutique.NOM_EMPLACEMENT_PAR_DEFAUT);
      final credentiel = depot.credentiel!;
      expect(
        hacheur.verifier(
          chiffres: "4827",
          sel: credentiel.sel,
          iterations: credentiel.iterations,
          empreinteAttendue: credentiel.empreinte,
        ),
        isTrue,
      );
    });

    test("le code n'est jamais stocke en clair", () async {
      await cas.executer(nomDeBoutique: "Boutique", nomDuGerant: "Awa", pin: "4827");
      expect(depot.credentiel!.empreinte, isNot(contains("4827")));
    });

    test("refuse un nom vide sans rien ecrire", () async {
      final resultat = await cas.executer(nomDeBoutique: "  ", nomDuGerant: "Awa", pin: "4827");
      expect(resultat.erreurOuNull, isA<ConfigurationInvalide>());
      expect(depot.boutiqueId, isNull);
    });

    test("refuse un code trop simple ou mal forme", () async {
      final faible = await cas.executer(nomDeBoutique: "B", nomDuGerant: "Awa", pin: "1234");
      expect(faible.erreurOuNull, isA<PinTropFaible>());
      final court = await cas.executer(nomDeBoutique: "B", nomDuGerant: "Awa", pin: "48");
      expect(court.erreurOuNull, isA<PinInvalide>());
      expect(depot.boutiqueId, isNull);
    });

    test("refuse une seconde configuration sur le meme appareil", () async {
      await cas.executer(nomDeBoutique: "Boutique", nomDuGerant: "Awa", pin: "4827");
      final seconde = await cas.executer(
        nomDeBoutique: "Autre",
        nomDuGerant: "Moussa",
        pin: "9061",
      );
      expect(seconde.erreurOuNull, isA<BoutiqueDejaConfiguree>());
    });
  });
}
