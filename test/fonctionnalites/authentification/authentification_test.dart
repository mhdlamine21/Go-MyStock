import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/authentification/domaine/cas_d_usage/definir_pin.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/cas_d_usage/reauthentifier_action_sensible.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/cas_d_usage/verifier_pin.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/action_sensible.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/erreurs_d_authentification.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/utilisateur.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/services/hacheur_de_pin.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";

import "../../aides/depots_authentification_en_memoire.dart";

Utilisateur utilisateur(String id, Role role, {bool estActif = true}) {
  return Utilisateur(
    id: id,
    boutiqueId: "boutique-1",
    nom: "Nom $id",
    role: role,
    estActif: estActif,
  );
}

void main() {
  late DepotDUtilisateursEnMemoire utilisateurs;
  late DepotDeCredentielsEnMemoire credentiels;
  late HorlogeFixe horloge;
  late VerifierPin verifierPin;
  late DefinirPin definirPin;
  late ReauthentifierActionSensible reauthentifier;

  setUp(() async {
    utilisateurs = DepotDUtilisateursEnMemoire();
    credentiels = DepotDeCredentielsEnMemoire();
    horloge = HorlogeFixe(DateTime.utc(2026, 10, 18, 8));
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
    reauthentifier = ReauthentifierActionSensible(
      depotDUtilisateurs: utilisateurs,
      verifierPin: verifierPin,
    );
    utilisateurs.utilisateurs["awa"] = utilisateur("awa", Role.gerant);
    utilisateurs.utilisateurs["moussa"] = utilisateur("moussa", Role.vendeur);
    await definirPin.executer(utilisateurId: "awa", nouveauPin: "2580");
    await definirPin.executer(utilisateurId: "moussa", nouveauPin: "1357");
  });

  group("DefinirPin", () {
    test("stocke une empreinte, jamais le code en clair", () async {
      final credentiel = credentiels.credentiels["awa"]!;
      expect(credentiel.empreinte, isNot(contains("2580")));
      expect(credentiel.empreinte.length, 64);
      expect(credentiel.sel.length, 32);
    });

    test("deux utilisateurs avec le meme code ont des empreintes differentes", () async {
      utilisateurs.utilisateurs["fatou"] = utilisateur("fatou", Role.vendeur);
      await definirPin.executer(utilisateurId: "fatou", nouveauPin: "2580");
      expect(
        credentiels.credentiels["fatou"]!.empreinte,
        isNot(credentiels.credentiels["awa"]!.empreinte),
      );
    });

    test("refuse un code trop simple", () async {
      utilisateurs.utilisateurs["fatou"] = utilisateur("fatou", Role.vendeur);
      final resultat = await definirPin.executer(utilisateurId: "fatou", nouveauPin: "1234");
      expect(resultat.erreurOuNull, isA<PinTropFaible>());
      expect(credentiels.credentiels["fatou"], isNull);
    });

    test("changer le code exige l'ancien", () async {
      final sansAncien = await definirPin.executer(utilisateurId: "awa", nouveauPin: "9081");
      expect(sansAncien.erreurOuNull, isA<AncienPinRequis>());

      final mauvais = await definirPin.executer(
        utilisateurId: "awa",
        nouveauPin: "9081",
        ancienPin: "0000",
      );
      expect(mauvais.erreurOuNull, isA<PinIncorrect>());

      final bon = await definirPin.executer(
        utilisateurId: "awa",
        nouveauPin: "9081",
        ancienPin: "2580",
      );
      expect(bon.estSucces, isTrue);
      expect((await verifierPin.executer(utilisateurId: "awa", pin: "9081")).estSucces, isTrue);
      expect((await verifierPin.executer(utilisateurId: "awa", pin: "2580")).estEchec, isTrue);
    });

    test("un utilisateur inconnu ou desactive est refuse", () async {
      final inconnu = await definirPin.executer(utilisateurId: "x", nouveauPin: "2580");
      expect(inconnu.erreurOuNull, isA<UtilisateurIntrouvable>());

      utilisateurs.utilisateurs["off"] = utilisateur("off", Role.vendeur, estActif: false);
      final inactif = await definirPin.executer(utilisateurId: "off", nouveauPin: "2580");
      expect(inactif.erreurOuNull, isA<UtilisateurInactif>());
    });
  });

  group("VerifierPin", () {
    test("accepte le bon code", () async {
      final resultat = await verifierPin.executer(utilisateurId: "moussa", pin: "1357");
      expect(resultat.valeurOuNull!.id, "moussa");
    });

    test("un mauvais code indique les essais restants", () async {
      final resultat = await verifierPin.executer(utilisateurId: "moussa", pin: "0000");
      final erreur = resultat.erreurOuNull! as PinIncorrect;
      expect(erreur.essaisRestants, 4);
    });

    test("un format invalide compte comme un echec", () async {
      await verifierPin.executer(utilisateurId: "moussa", pin: "abc");
      expect(credentiels.credentiels["moussa"]!.echecsConsecutifs, 1);
    });

    test("le cinquieme echec verrouille le compte", () async {
      for (var i = 0; i < 4; i++) {
        await verifierPin.executer(utilisateurId: "moussa", pin: "0000");
      }
      final cinquieme = await verifierPin.executer(utilisateurId: "moussa", pin: "0000");
      final erreur = cinquieme.erreurOuNull! as CompteVerrouille;
      expect(erreur.deverrouilleLe, DateTime.utc(2026, 10, 18, 8, 0, 30));
    });

    test("pendant le verrouillage meme le bon code est refuse", () async {
      for (var i = 0; i < 5; i++) {
        await verifierPin.executer(utilisateurId: "moussa", pin: "0000");
      }
      horloge.avancer(const Duration(seconds: 10));
      final resultat = await verifierPin.executer(utilisateurId: "moussa", pin: "1357");
      expect(resultat.erreurOuNull, isA<CompteVerrouille>());
    });

    test("apres le delai le bon code passe et remet le compteur a zero", () async {
      for (var i = 0; i < 5; i++) {
        await verifierPin.executer(utilisateurId: "moussa", pin: "0000");
      }
      horloge.avancer(const Duration(seconds: 31));
      final resultat = await verifierPin.executer(utilisateurId: "moussa", pin: "1357");
      expect(resultat.estSucces, isTrue);
      expect(credentiels.credentiels["moussa"]!.echecsConsecutifs, 0);
      expect(credentiels.credentiels["moussa"]!.verrouilleJusqua, isNull);
    });

    test("un nouvel echec apres deverrouillage double le delai", () async {
      for (var i = 0; i < 5; i++) {
        await verifierPin.executer(utilisateurId: "moussa", pin: "0000");
      }
      horloge.avancer(const Duration(seconds: 31));
      final resultat = await verifierPin.executer(utilisateurId: "moussa", pin: "0000");
      final erreur = resultat.erreurOuNull! as CompteVerrouille;
      expect(erreur.deverrouilleLe.difference(horloge.maintenant()), const Duration(minutes: 1));
    });

    test("un succes avant le seuil remet le compteur a zero", () async {
      await verifierPin.executer(utilisateurId: "moussa", pin: "0000");
      await verifierPin.executer(utilisateurId: "moussa", pin: "0000");
      await verifierPin.executer(utilisateurId: "moussa", pin: "1357");
      expect(credentiels.credentiels["moussa"]!.echecsConsecutifs, 0);
    });

    test("refuse un compte desactive, inconnu ou sans code", () async {
      utilisateurs.utilisateurs["off"] = utilisateur("off", Role.vendeur, estActif: false);
      utilisateurs.utilisateurs["neuf"] = utilisateur("neuf", Role.vendeur);
      expect(
        (await verifierPin.executer(utilisateurId: "off", pin: "2580")).erreurOuNull,
        isA<UtilisateurInactif>(),
      );
      expect(
        (await verifierPin.executer(utilisateurId: "x", pin: "2580")).erreurOuNull,
        isA<UtilisateurIntrouvable>(),
      );
      expect(
        (await verifierPin.executer(utilisateurId: "neuf", pin: "2580")).erreurOuNull,
        isA<CredentielAbsent>(),
      );
    });
  });

  group("ReauthentifierActionSensible", () {
    test("le gerant avec le bon code approuve l'annulation", () async {
      final resultat = await reauthentifier.executer(
        approbateurId: "awa",
        pin: "2580",
        action: ActionSensible.annulerVente,
      );
      expect(resultat.valeurOuNull!.id, "awa");
    });

    test("un vendeur ne peut pas approuver, meme avec son bon code", () async {
      final resultat = await reauthentifier.executer(
        approbateurId: "moussa",
        pin: "1357",
        action: ActionSensible.annulerVente,
      );
      expect(resultat.erreurOuNull, isA<ApprobationRefusee>());
    });

    test("un mauvais code du gerant est refuse et compte comme un echec", () async {
      final resultat = await reauthentifier.executer(
        approbateurId: "awa",
        pin: "0000",
        action: ActionSensible.vendreLotExpire,
      );
      expect(resultat.erreurOuNull, isA<PinIncorrect>());
      expect(credentiels.credentiels["awa"]!.echecsConsecutifs, 1);
    });

    test("chaque action sensible correspond a une permission du gerant", () {
      for (final action in ActionSensible.values) {
        expect(action.permissionRequise, isA<Permission>());
      }
    });
  });
}
