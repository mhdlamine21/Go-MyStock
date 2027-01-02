import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/authentification/donnees/service_biometrie.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/securite/role.dart";

import "../../aide_base_en_memoire.dart";

class _FauxCapteur implements CapteurBiometrique {
  _FauxCapteur({required this.disponible, required this.reussit});

  bool disponible;
  bool reussit;

  @override
  Future<bool> estDisponible() async => disponible;

  @override
  Future<bool> authentifier() async => reussit;
}

void main() {
  test("option biometrie independante par utilisateur", () async {
    final base = creerBaseEnMemoire();
    addTearDown(base.close);
    await base.into(base.boutiques).insert(
          BoutiquesCompanion.insert(
            id: "b-1",
            nom: "Boutique",
            creeLe: DateTime.utc(2027, 1, 1),
          ),
        );
    await base.into(base.utilisateurs).insert(
          UtilisateursCompanion.insert(
            id: "u-1",
            boutiqueId: "b-1",
            nom: "Awa",
            role: Role.gerant,
            creeLe: DateTime.utc(2027, 1, 1),
          ),
        );
    await base.into(base.credentielsLocaux).insert(
          CredentielsLocauxCompanion.insert(
            utilisateurId: "u-1",
            sel: "sel-1",
            empreinte: "emp-1",
            iterations: 1000,
            modifieLe: DateTime.utc(2027, 1, 1),
          ),
        );

    final capteur = _FauxCapteur(disponible: true, reussit: true);
    final service = ServiceBiometrie(base, capteur);

    expect(await service.estActiveePour("u-1"), isFalse);
    expect(await service.verifierPour("u-1"), isFalse);

    await service.definirPour("u-1", true);
    expect(await service.estActiveePour("u-1"), isTrue);
    expect(await service.verifierPour("u-1"), isTrue);

    capteur.reussit = false;
    expect(await service.verifierPour("u-1"), isFalse);

    await service.definirPour("u-1", false);
    expect(await service.estActiveePour("u-1"), isFalse);
  });
}
