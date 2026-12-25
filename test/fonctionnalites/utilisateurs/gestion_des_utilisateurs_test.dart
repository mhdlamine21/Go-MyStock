import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/authentification/domaine/cas_d_usage/verifier_pin.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/credentiel.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/erreurs_d_authentification.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/utilisateur.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/services/hacheur_de_pin.dart";
import "package:go_mystock/fonctionnalites/utilisateurs/domaine/cas_d_usage/changer_statut_d_utilisateur.dart";
import "package:go_mystock/fonctionnalites/utilisateurs/domaine/cas_d_usage/creer_utilisateur.dart";
import "package:go_mystock/fonctionnalites/utilisateurs/domaine/cas_d_usage/reinitialiser_pin.dart";
import "package:go_mystock/fonctionnalites/utilisateurs/domaine/entites/erreurs_d_utilisateurs.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/erreurs_de_vente.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/resultat.dart";

import "../../aides/depots_authentification_en_memoire.dart";
import "../../aides/depots_en_memoire.dart";

Utilisateur compte(String id, Role role, {bool estActif = true, String? nom}) {
  return Utilisateur(
    id: id,
    boutiqueId: "boutique-1",
    nom: nom ?? "Nom $id",
    role: role,
    estActif: estActif,
  );
}

void main() {
  late DepotDUtilisateursEnMemoire utilisateurs;
  late DepotDeCredentielsEnMemoire credentiels;
  late HacheurDePin hacheur;
  late HorlogeFixe horloge;

  setUp(() {
    utilisateurs = DepotDUtilisateursEnMemoire();
    credentiels = DepotDeCredentielsEnMemoire();
    hacheur = HacheurDePin();
    horloge = HorlogeFixe(DateTime.utc(2026, 10, 22, 8));
    utilisateurs.utilisateurs["awa"] = compte("awa", Role.gerant, nom: "Awa");
    utilisateurs.utilisateurs["moussa"] = compte("moussa", Role.vendeur, nom: "Moussa");
  });

  group("CreerUtilisateur", () {
    late CreerUtilisateur cas;

    setUp(() {
      cas = CreerUtilisateur(
        depotDUtilisateurs: utilisateurs,
        hacheur: hacheur,
        generateur: GenerateurSequentiel(),
        horloge: horloge,
      );
    });

    Future<Resultat<Utilisateur>> creer({
      Role approbateur = Role.gerant,
      String nom = "Fatou",
      Role role = Role.vendeur,
      String pin = "2580",
    }) {
      return cas.executer(
        boutiqueId: "boutique-1",
        roleDeLApprobateur: approbateur,
        nom: nom,
        role: role,
        pin: pin,
      );
    }

    test("cree un compte actif avec une empreinte, jamais le code en clair", () async {
      final resultat = await creer();
      final cree = resultat.valeurOuNull!;
      expect(cree.nom, "Fatou");
      expect(cree.role, Role.vendeur);
      expect(cree.estActif, isTrue);
      final credentiel = utilisateurs.credentielsCrees[cree.id]!;
      expect(credentiel.empreinte, isNot(contains("2580")));
      expect(credentiel.empreinte.length, 64);
    });

    test("le nouveau compte peut se connecter avec son code", () async {
      final cree = (await creer()).valeurOuNull!;
      credentiels.credentiels[cree.id] = utilisateurs.credentielsCrees[cree.id]!;
      final verification = await VerifierPin(
        depotDUtilisateurs: utilisateurs,
        depotDeCredentiels: credentiels,
        hacheur: hacheur,
        horloge: horloge,
      ).executer(utilisateurId: cree.id, pin: "2580");
      expect(verification.estSucces, isTrue);
    });

    test("un vendeur ou un magasinier ne cree pas de compte", () async {
      expect((await creer(approbateur: Role.vendeur)).erreurOuNull, isA<PermissionRefusee>());
      expect((await creer(approbateur: Role.magasinier)).erreurOuNull, isA<PermissionRefusee>());
    });

    test("on ne cree pas un second gerant", () async {
      final resultat = await creer(role: Role.gerant);
      expect(resultat.erreurOuNull, isA<ActionInterdite>());
    });

    test("refuse un nom vide", () async {
      expect((await creer(nom: "  ")).erreurOuNull, isA<UtilisateurInvalide>());
    });

    test("refuse un nom deja pris, sans tenir compte des majuscules", () async {
      expect((await creer(nom: "moussa")).erreurOuNull, isA<NomDejaUtilise>());
    });

    test("un compte desactive garde son nom : il ne peut pas etre reutilise", () async {
      utilisateurs.utilisateurs["ancien"] = compte(
        "ancien",
        Role.vendeur,
        estActif: false,
        nom: "Ibou",
      );
      expect((await creer(nom: "Ibou")).erreurOuNull, isA<NomDejaUtilise>());
    });

    test("refuse un code trop simple", () async {
      expect((await creer(pin: "1234")).erreurOuNull, isA<PinTropFaible>());
      expect(utilisateurs.credentielsCrees, isEmpty);
    });
  });

  group("ChangerStatutDUtilisateur", () {
    late ChangerStatutDUtilisateur cas;

    setUp(() {
      cas = ChangerStatutDUtilisateur(depotDUtilisateurs: utilisateurs);
    });

    Future<Resultat<void>> changer(String cible, bool actif, {Role approbateur = Role.gerant}) {
      return cas.executer(
        boutiqueId: "boutique-1",
        approbateurId: "awa",
        roleDeLApprobateur: approbateur,
        utilisateurId: cible,
        estActif: actif,
      );
    }

    test("desactive puis reactive un vendeur", () async {
      await changer("moussa", false);
      expect(utilisateurs.utilisateurs["moussa"]!.estActif, isFalse);
      await changer("moussa", true);
      expect(utilisateurs.utilisateurs["moussa"]!.estActif, isTrue);
    });

    test("un compte desactive ne peut plus se connecter", () async {
      credentiels.credentiels["moussa"] = Credentiel(
        utilisateurId: "moussa",
        sel: hacheur.genererSel(),
        empreinte: "00",
        iterations: 1,
        echecsConsecutifs: 0,
      );
      await changer("moussa", false);
      final verification = await VerifierPin(
        depotDUtilisateurs: utilisateurs,
        depotDeCredentiels: credentiels,
        hacheur: hacheur,
        horloge: horloge,
      ).executer(utilisateurId: "moussa", pin: "2580");
      expect(verification.erreurOuNull, isA<UtilisateurInactif>());
    });

    test("le gerant ne peut pas etre desactive", () async {
      final resultat = await changer("awa", false);
      expect(resultat.erreurOuNull, isA<ActionInterdite>());
      expect(utilisateurs.utilisateurs["awa"]!.estActif, isTrue);
    });

    test("un vendeur ne peut rien changer", () async {
      final resultat = await changer("moussa", false, approbateur: Role.vendeur);
      expect(resultat.erreurOuNull, isA<PermissionRefusee>());
      expect(utilisateurs.utilisateurs["moussa"]!.estActif, isTrue);
    });

    test("un compte inconnu ou d'une autre boutique est introuvable", () async {
      utilisateurs.utilisateurs["etranger"] = Utilisateur(
        id: "etranger",
        boutiqueId: "boutique-2",
        nom: "Autre",
        role: Role.vendeur,
        estActif: true,
      );
      expect((await changer("inconnu", false)).erreurOuNull, isA<UtilisateurIntrouvable>());
      expect((await changer("etranger", false)).erreurOuNull, isA<UtilisateurIntrouvable>());
    });
  });

  group("ReinitialiserPin", () {
    late ReinitialiserPin cas;

    setUp(() {
      cas = ReinitialiserPin(
        depotDUtilisateurs: utilisateurs,
        depotDeCredentiels: credentiels,
        hacheur: hacheur,
      );
    });

    Future<Resultat<void>> reinitialiser(
      String cible,
      String pin, {
      Role approbateur = Role.gerant,
    }) {
      return cas.executer(
        boutiqueId: "boutique-1",
        approbateurId: "awa",
        roleDeLApprobateur: approbateur,
        utilisateurId: cible,
        nouveauPin: pin,
      );
    }

    test("fixe un nouveau code et leve le verrouillage", () async {
      credentiels.credentiels["moussa"] = Credentiel(
        utilisateurId: "moussa",
        sel: hacheur.genererSel(),
        empreinte: "00",
        iterations: 1,
        echecsConsecutifs: 5,
        verrouilleJusqua: DateTime.utc(2026, 10, 22, 9),
      );
      final resultat = await reinitialiser("moussa", "2580");
      expect(resultat.estSucces, isTrue);
      final credentiel = credentiels.credentiels["moussa"]!;
      expect(credentiel.echecsConsecutifs, 0);
      expect(credentiel.verrouilleJusqua, isNull);
      expect(credentiel.estVerrouille(horloge.maintenant()), isFalse);

      final verification = await VerifierPin(
        depotDUtilisateurs: utilisateurs,
        depotDeCredentiels: credentiels,
        hacheur: hacheur,
        horloge: horloge,
      ).executer(utilisateurId: "moussa", pin: "2580");
      expect(verification.estSucces, isTrue);
    });

    test("le gerant n'utilise pas cette voie pour son propre code", () async {
      final resultat = await reinitialiser("awa", "2580");
      expect(resultat.erreurOuNull, isA<ActionInterdite>());
    });

    test("refuse un code trop simple", () async {
      final resultat = await reinitialiser("moussa", "0000");
      expect(resultat.erreurOuNull, isA<PinTropFaible>());
      expect(credentiels.credentiels, isEmpty);
    });

    test("un vendeur ne reinitialise rien", () async {
      final resultat = await reinitialiser("moussa", "2580", approbateur: Role.vendeur);
      expect(resultat.erreurOuNull, isA<PermissionRefusee>());
    });
  });
}
