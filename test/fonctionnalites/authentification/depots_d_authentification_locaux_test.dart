import "package:drift/drift.dart" hide isNull;
import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/authentification/domaine/cas_d_usage/definir_pin.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/cas_d_usage/verifier_pin.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/erreurs_d_authentification.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/services/hacheur_de_pin.dart";
import "package:go_mystock/fonctionnalites/authentification/donnees/depot_de_credentiels_local.dart";
import "package:go_mystock/fonctionnalites/authentification/donnees/depot_d_utilisateurs_local.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";

import "../../aide_base_en_memoire.dart";
import "../../aides/depots_en_memoire.dart";

void main() {
  late BaseLocale base;
  late HorlogeFixe horloge;
  late DepotDUtilisateursLocal utilisateurs;
  late DepotDeCredentielsLocal credentiels;
  late VerifierPin verifierPin;
  late DefinirPin definirPin;

  Future<void> ajouterUtilisateur(String id, Role role, {bool estActif = true}) async {
    await base.into(base.utilisateurs).insert(
          UtilisateursCompanion.insert(
            id: id,
            boutiqueId: BOUTIQUE_TEST,
            nom: "Nom $id",
            role: role,
            estActif: Value(estActif),
            creeLe: DateTime.utc(2026, 9, 1),
          ),
        );
  }

  setUp(() async {
    base = creerBaseEnMemoire();
    await preparerCatalogue(base);
    horloge = HorlogeFixe(DateTime.utc(2026, 10, 18, 8));
    utilisateurs = DepotDUtilisateursLocal(base, horloge, GenerateurSequentiel());
    credentiels = DepotDeCredentielsLocal(base, horloge);
    final hacheur = HacheurDePin();
    verifierPin = VerifierPin(
      depotDUtilisateurs: utilisateurs,
      depotDeCredentiels: credentiels,
      hacheur: hacheur,
      horloge: horloge,
    );
    definirPin = DefinirPin(
      depotDUtilisateurs: utilisateurs,
      depotDeCredentiels: credentiels,
      hacheur: hacheur,
      verifierPin: verifierPin,
    );
    await ajouterUtilisateur("awa", Role.gerant);
    await ajouterUtilisateur("moussa", Role.vendeur);
    await ajouterUtilisateur("ancien", Role.vendeur, estActif: false);
  });

  tearDown(() async {
    await base.close();
  });

  group("depots d'authentification locaux", () {
    test("liste seulement les utilisateurs actifs de la boutique, par nom", () async {
      final actifs = await utilisateurs.listerActifs(BOUTIQUE_TEST);
      expect(actifs.map((utilisateur) => utilisateur.id).toList(), ["awa", "moussa"]);
    });

    test("le role est relu depuis la base", () async {
      final awa = await utilisateurs.trouver("awa");
      expect(awa!.role, Role.gerant);
      expect(await utilisateurs.trouver("inconnu"), isNull);
    });

    test("le code survit a une relecture de la base", () async {
      await definirPin.executer(utilisateurId: "moussa", nouveauPin: "1357");
      final resultat = await verifierPin.executer(utilisateurId: "moussa", pin: "1357");
      expect(resultat.estSucces, isTrue);
    });

    test("le verrouillage est conserve en base", () async {
      await definirPin.executer(utilisateurId: "moussa", nouveauPin: "1357");
      for (var i = 0; i < 5; i++) {
        await verifierPin.executer(utilisateurId: "moussa", pin: "0000");
      }
      final credentiel = await credentiels.trouver("moussa");
      expect(credentiel!.echecsConsecutifs, 5);
      expect(credentiel.estVerrouille(horloge.maintenant()), isTrue);

      final resultat = await verifierPin.executer(utilisateurId: "moussa", pin: "1357");
      expect(resultat.erreurOuNull, isA<CompteVerrouille>());

      horloge.avancer(const Duration(seconds: 31));
      expect((await verifierPin.executer(utilisateurId: "moussa", pin: "1357")).estSucces, isTrue);
    });

    test("enregistrer remplace le credentiel existant", () async {
      await definirPin.executer(utilisateurId: "awa", nouveauPin: "2580");
      final avant = await credentiels.trouver("awa");
      await definirPin.executer(utilisateurId: "awa", nouveauPin: "9081", ancienPin: "2580");
      final apres = await credentiels.trouver("awa");
      expect(apres!.empreinte, isNot(avant!.empreinte));
      expect(await base.select(base.credentielsLocaux).get(), hasLength(1));
    });
  });
}
