import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/synchronisation/domaine/cas_d_usage/enroler_l_appareil.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/cas_d_usage/gerer_les_appareils.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/identite_serveur.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/passerelle_d_identite.dart";
import "package:go_mystock/noyau/securite/role.dart";

class _IdentiteFausse implements IdentiteServeur {
  final List<String> appels = [];

  @override
  bool get estConnecte => appels.isNotEmpty && appels.last != "deconnexion";

  @override
  Stream<bool> get changements => const Stream<bool>.empty();

  @override
  Future<void> connecterLeGerant({
    required String courriel,
    required String motDePasse,
    required bool estNouveauCompte,
  }) async {
    appels.add("gerant:$courriel:$estNouveauCompte");
  }

  @override
  Future<void> connecterEnAnonyme() async {
    appels.add("anonyme");
  }

  @override
  Future<void> deconnecter() async {
    appels.add("deconnexion");
  }
}

class _PasserelleFausse implements PasserelleDIdentite {
  RefusDIdentite? refus;
  final List<String> appels = [];

  @override
  Future<void> ouvrirLaBoutique({
    required String boutiqueId,
    required String emplacementId,
    required String nomDeBoutique,
    required String nomAppareil,
    required String utilisateurId,
    required String nomUtilisateur,
  }) async {
    appels.add("ouvrir:$boutiqueId:$nomAppareil");
    if (refus != null) {
      throw refus!;
    }
  }

  @override
  Future<CodeDEnrolement> creerUnCode(Role role) async {
    appels.add("code:${role.name}");
    return CodeDEnrolement(code: "12345678", expireLe: DateTime.utc(2026, 10, 27, 21));
  }

  @override
  Future<AppareilRejoint> rejoindre({
    required String code,
    required String nomAppareil,
    required String utilisateurId,
    required String nomUtilisateur,
  }) async {
    appels.add("rejoindre:$code");
    if (refus != null) {
      throw refus!;
    }
    return const AppareilRejoint(
      role: Role.vendeur,
      boutiqueId: "boutique-12345",
      emplacementId: "emplacement-12345",
      nomDeBoutique: "Chez Awa",
    );
  }

  @override
  Future<List<AppareilDeLaBoutique>> lister() async {
    appels.add("lister");
    return const [];
  }

  @override
  Future<void> revoquer(String appareilId) async {
    appels.add("revoquer:$appareilId");
  }
}

void main() {
  late _IdentiteFausse identite;
  late _PasserelleFausse passerelle;
  late EnrolerLAppareil enrolement;

  setUp(() {
    identite = _IdentiteFausse();
    passerelle = _PasserelleFausse();
    enrolement = EnrolerLAppareil(identite: identite, passerelle: passerelle);
  });

  test("le gerant se connecte puis ouvre la boutique", () async {
    await enrolement.ouvrirLaBoutique(
      courriel: "a@b.sn",
      motDePasse: "secret123",
      estNouveauCompte: true,
      boutiqueId: "boutique-12345",
      emplacementId: "emplacement-12345",
      nomDeBoutique: "Chez Awa",
      nomAppareil: "Tecno",
      utilisateurId: "utilisateur-1",
      nomUtilisateur: "Awa",
    );
    expect(identite.appels, ["gerant:a@b.sn:true"]);
    expect(passerelle.appels, ["ouvrir:boutique-12345:Tecno"]);
  });

  test("un autre telephone rejoint avec le code et recoit son role", () async {
    final rejoint = await enrolement.rejoindre(
      code: " 12345678 ",
      nomAppareil: "Itel",
      utilisateurId: "utilisateur-2",
      nomUtilisateur: "Moussa",
    );
    expect(rejoint.role, Role.vendeur);
    expect(rejoint.boutiqueId, "boutique-12345");
    expect(rejoint.emplacementId, "emplacement-12345");
    expect(identite.appels, ["anonyme"]);
    expect(passerelle.appels, ["rejoindre:12345678"]);
  });

  test("un code refuse deconnecte le compte anonyme et relance l'erreur", () async {
    passerelle.refus = const RefusDIdentite(code: "permission-denied", message: "code expire");
    await expectLater(
      enrolement.rejoindre(
        code: "12345678",
        nomAppareil: "Itel",
        utilisateurId: "utilisateur-2",
        nomUtilisateur: "Moussa",
      ),
      throwsA(isA<RefusDIdentite>()),
    );
    expect(identite.appels, ["anonyme", "deconnexion"]);
    expect(identite.estConnecte, isFalse);
  });

  test("le gerant invite et revoque par la passerelle", () async {
    final gestion = GererLesAppareils(passerelle);
    final invitation = await gestion.inviter(Role.magasinier);
    await gestion.revoquer("tel-2");
    expect(invitation.code, "12345678");
    expect(passerelle.appels, ["code:magasinier", "revoquer:tel-2"]);
  });
}
