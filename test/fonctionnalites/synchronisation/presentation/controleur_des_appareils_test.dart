import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/configuration/domaine/cas_d_usage/gerer_les_parametres.dart";
import "package:go_mystock/fonctionnalites/configuration/domaine/depots/depot_de_parametres.dart";
import "package:go_mystock/fonctionnalites/configuration/domaine/entites/parametres_de_boutique.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/identite_serveur.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/passerelle_d_identite.dart";
import "package:go_mystock/fonctionnalites/synchronisation/presentation/controleur_des_appareils.dart";
import "package:go_mystock/fonctionnalites/synchronisation/presentation/messages_d_identite.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/securite/session_de_travail.dart";
import "package:go_mystock/noyau/temps/horloge.dart";

class _IdentiteFausse implements IdentiteServeur {
  bool estConnecteMaintenant = false;
  String? refusDeConnexion;

  @override
  bool get estConnecte => estConnecteMaintenant;

  @override
  Stream<bool> get changements => const Stream<bool>.empty();

  @override
  Future<void> connecterLeGerant({
    required String courriel,
    required String motDePasse,
    required bool estNouveauCompte,
  }) async {
    final refus = refusDeConnexion;
    if (refus != null) {
      throw IdentiteIndisponible(refus);
    }
    estConnecteMaintenant = true;
  }

  @override
  Future<void> connecterEnAnonyme() async {}

  @override
  Future<void> deconnecter() async {}
}

class _ParametresFaux implements DepotDeParametres {
  @override
  Future<ParametresDeBoutique?> lire(String boutiqueId) async {
    return const ParametresDeBoutique(
      nomDeBoutique: "Chez Awa",
      delaiDInactivite: Duration(minutes: 5),
    );
  }

  @override
  Future<void> enregistrer({
    required String boutiqueId,
    required String nomDeBoutique,
    required int delaiDInactiviteEnMinutes,
    required DateTime modifieLe,
  }) async {}
}

class _PasserelleFausse implements PasserelleDIdentite {
  final List<String> appels = [];
  List<AppareilDeLaBoutique> appareils = [];
  RefusDIdentite? refus;

  @override
  Future<void> ouvrirLaBoutique({
    required String boutiqueId,
    required String emplacementId,
    required String nomDeBoutique,
    required String nomAppareil,
    required String utilisateurId,
    required String nomUtilisateur,
  }) async {
    appels.add("ouvrir:$boutiqueId:$emplacementId");
  }

  @override
  Future<CodeDEnrolement> creerUnCode(Role role) async {
    final erreur = refus;
    if (erreur != null) {
      throw erreur;
    }
    return CodeDEnrolement(code: "12345678", expireLe: DateTime.utc(2026, 10, 27, 21));
  }

  @override
  Future<AppareilRejoint> rejoindre({
    required String code,
    required String nomAppareil,
    required String utilisateurId,
    required String nomUtilisateur,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<List<AppareilDeLaBoutique>> lister() async {
    appels.add("lister");
    return appareils;
  }

  @override
  Future<void> revoquer(String appareilId) async {
    appels.add("revoquer:$appareilId");
  }
}

void main() {
  late _IdentiteFausse identite;
  late _PasserelleFausse passerelle;
  late ProviderContainer conteneur;

  setUp(() {
    identite = _IdentiteFausse();
    passerelle = _PasserelleFausse();
    conteneur = ProviderContainer(
      overrides: [
        fournisseurIdentiteServeur.overrideWithValue(identite),
        fournisseurPasserelleDIdentite.overrideWithValue(passerelle),
        fournisseurGererLesParametres.overrideWithValue(
          GererLesParametres(
            depotDeParametres: _ParametresFaux(),
            horloge: HorlogeFixe(DateTime.utc(2026, 10, 27, 20)),
          ),
        ),
      ],
    );
    addTearDown(conteneur.dispose);
    conteneur.read(fournisseurSession.notifier).ouvrir(
      const SessionDeTravail(
        utilisateurId: "u1",
        nomAffiche: "Awa",
        role: Role.gerant,
        boutiqueId: "boutique-12345",
        emplacementId: "emplacement-1",
      ),
    );
    conteneur.listen(fournisseurControleurDesAppareils, (_, __) {});
  });

  test("sans compte connecte, rien n'est demande au serveur", () async {
    await conteneur.read(fournisseurControleurDesAppareils.notifier).charger();
    expect(passerelle.appels, isEmpty);
    expect(conteneur.read(fournisseurControleurDesAppareils).estEnChargement, isFalse);
  });

  test("connecter ouvre la boutique de la session puis charge la liste", () async {
    passerelle.appareils = [
      const AppareilDeLaBoutique(
        id: "tel-1",
        nom: "Appareil de Awa",
        role: Role.gerant,
        estRevoque: false,
        creeLe: null,
      ),
    ];
    final message = await conteneur.read(fournisseurControleurDesAppareils.notifier).connecter(
      courriel: " a@b.sn ",
      motDePasse: "secret123",
      estNouveauCompte: true,
    );
    expect(message, isNull);
    expect(passerelle.appels, ["ouvrir:boutique-12345:emplacement-1", "lister"]);
    expect(conteneur.read(fournisseurControleurDesAppareils).appareils, hasLength(1));
  });

  test("un mot de passe faible donne un message clair", () async {
    identite.refusDeConnexion = "weak-password";
    final message = await conteneur.read(fournisseurControleurDesAppareils.notifier).connecter(
      courriel: "a@b.sn",
      motDePasse: "1",
      estNouveauCompte: true,
    );
    expect(message, contains("trop court"));
    expect(passerelle.appels, isEmpty);
  });

  test("inviter garde le code, le masquer l'efface", () async {
    final controleur = conteneur.read(fournisseurControleurDesAppareils.notifier);
    await controleur.inviter(Role.vendeur);
    expect(conteneur.read(fournisseurControleurDesAppareils).invitation?.code, "12345678");
    controleur.fermerLInvitation();
    expect(conteneur.read(fournisseurControleurDesAppareils).invitation, isNull);
  });

  test("un refus du serveur devient un message", () async {
    passerelle.refus = const RefusDIdentite(code: "permission-denied", message: "x");
    final controleur = conteneur.read(fournisseurControleurDesAppareils.notifier);
    await controleur.inviter(Role.vendeur);
    expect(conteneur.read(fournisseurControleurDesAppareils).messageDErreur, isNotNull);
  });

  test("revoquer recharge la liste", () async {
    identite.estConnecteMaintenant = true;
    await conteneur.read(fournisseurControleurDesAppareils.notifier).revoquer("tel-2");
    expect(passerelle.appels, ["revoquer:tel-2", "lister"]);
  });

  test("les codes d'erreur connus ont un message", () {
    const refus = RefusDIdentite(code: "already-exists", message: "x");
    expect(MessagesDIdentite.pourRefus(refus), contains("déjà utilisé"));
    expect(
      MessagesDIdentite.pourConnexion(const IdentiteIndisponible("invalid-credential")),
      contains("incorrect"),
    );
  });
}
