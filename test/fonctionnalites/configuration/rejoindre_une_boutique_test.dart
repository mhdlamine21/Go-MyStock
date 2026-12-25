import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/authentification/domaine/entites/erreurs_d_authentification.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/utilisateur.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/services/hacheur_de_pin.dart";
import "package:go_mystock/fonctionnalites/configuration/domaine/cas_d_usage/rejoindre_une_boutique.dart";
import "package:go_mystock/fonctionnalites/configuration/domaine/entites/erreurs_de_configuration.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/resultat.dart";

import "../../aides/depots_en_memoire.dart";
import "configurer_boutique_test.dart";

void main() {
  late DepotDeConfigurationEnMemoire depot;
  late RejoindreUneBoutique cas;

  setUp(() {
    depot = DepotDeConfigurationEnMemoire();
    cas = RejoindreUneBoutique(
      depotDeConfiguration: depot,
      hacheur: HacheurDePin(),
      generateur: GenerateurSequentiel(),
      horloge: HorlogeFixe(DateTime.utc(2026, 10, 27, 20)),
    );
  });

  Future<Resultat<Utilisateur>> executer({String pin = "4827", String nom = "Moussa"}) {
    return cas.executer(
      utilisateurId: "utilisateur-invite",
      boutiqueId: "boutique-12345",
      emplacementId: "emplacement-12345",
      nomDeBoutique: " Chez Awa ",
      role: Role.vendeur,
      nomDeLUtilisateur: nom,
      pin: pin,
    );
  }

  test("recree la boutique avec les identifiants du gerant et le role du code", () async {
    final resultat = await executer();
    final utilisateur = resultat.valeurOuNull;
    expect(utilisateur?.role, Role.vendeur);
    expect(utilisateur?.boutiqueId, "boutique-12345");
    expect(utilisateur?.id, "utilisateur-invite");
    expect(depot.boutiqueId, "boutique-12345");
    expect(depot.emplacementIdEcrit, "emplacement-12345");
    expect(depot.nomDeBoutiqueEcrit, "Chez Awa");
    expect(depot.credentiel?.utilisateurId, utilisateur?.id);
  });

  test("verifier refuse un nom vide ou un code trop simple avant d'utiliser le code", () async {
    expect(await cas.verifier(nomDeLUtilisateur: "  ", pin: "4827"), isA<ConfigurationInvalide>());
    expect(await cas.verifier(nomDeLUtilisateur: "Moussa", pin: "1234"), isA<PinTropFaible>());
    expect(await cas.verifier(nomDeLUtilisateur: "Moussa", pin: "4827"), isNull);
  });

  test("refuse si le telephone a deja une boutique", () async {
    depot.boutiqueId = "autre-boutique";
    expect(
      await cas.verifier(nomDeLUtilisateur: "Moussa", pin: "4827"),
      isA<BoutiqueDejaConfiguree>(),
    );
    final resultat = await executer();
    expect(resultat.erreurOuNull, isA<BoutiqueDejaConfiguree>());
  });

  test("un nom de boutique vide cote serveur donne un nom par defaut", () async {
    await cas.executer(
      utilisateurId: "utilisateur-invite",
      boutiqueId: "boutique-12345",
      emplacementId: "emplacement-12345",
      nomDeBoutique: "  ",
      role: Role.magasinier,
      nomDeLUtilisateur: "Moussa",
      pin: "4827",
    );
    expect(depot.nomDeBoutiqueEcrit, "Ma boutique");
  });
}
