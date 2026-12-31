import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/credit/domaine/cas_d_usage/gerer_le_credit.dart";
import "package:go_mystock/fonctionnalites/credit/domaine/entites/client_credit.dart";
import "package:go_mystock/fonctionnalites/credit/donnees/depot_de_credit_local.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/mode_de_paiement.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/montant.dart";

import "../../aide_base_en_memoire.dart";
import "../../aides/depots_en_memoire.dart";

void main() {
  late BaseLocale base;
  late HorlogeFixe horloge;
  late DepotDeCreditLocal depot;
  late GererLeCredit service;

  setUp(() async {
    base = creerBaseEnMemoire();
    await preparerCatalogue(base);
    horloge = HorlogeFixe(DateTime.utc(2026, 12, 31, 10));
    depot = DepotDeCreditLocal(base);
    service = GererLeCredit(
      depot: depot,
      generateur: GenerateurSequentiel(),
      horloge: horloge,
    );
  });

  tearDown(() async {
    await base.close();
  });

  test("nom et telephone sont obligatoires pour creer un client", () async {
    final sansNom = await service.creerClient(
      boutiqueId: BOUTIQUE_TEST,
      nom: "   ",
      telephone: "770001122",
      plafondCredit: const Montant(50000),
    );
    expect(sansNom.erreurOuNull, isA<ClientCreditInvalide>());

    final sansTel = await service.creerClient(
      boutiqueId: BOUTIQUE_TEST,
      nom: "Awa Fall",
      telephone: "",
      plafondCredit: const Montant(50000),
    );
    expect(sansTel.erreurOuNull, isA<ClientCreditInvalide>());
  });

  test("paiement partiel puis total : le solde est calcule dynamiquement", () async {
    final client = (await service.creerClient(
      boutiqueId: BOUTIQUE_TEST,
      nom: "Ibrahima Sow",
      telephone: "771112233",
      plafondCredit: const Montant(100000),
    )).valeurOuNull!;

    final dette = (await service.enregistrerDette(
      boutiqueId: BOUTIQUE_TEST,
      clientId: client.id,
      montant: const Montant(15000),
      roleDemandeur: Role.vendeur,
    )).valeurOuNull!;

    expect((await service.calculerSoldeClient(client.id)).francs, 15000);

    final partiel = await service.enregistrerPaiement(
      detteId: dette.id,
      montant: const Montant(6000),
      modeDePaiement: ModeDePaiement.especes,
      utilisateurId: "u-1",
    );
    expect(partiel.estSucces, isTrue);
    expect((await service.calculerSoldeClient(client.id)).francs, 9000);

    final trop = await service.enregistrerPaiement(
      detteId: dette.id,
      montant: const Montant(10000),
      modeDePaiement: ModeDePaiement.wave,
      utilisateurId: "u-1",
    );
    expect(trop.erreurOuNull, isA<MontantPaiementInvalide>());

    final soldeFinal = await service.enregistrerPaiement(
      detteId: dette.id,
      montant: const Montant(9000),
      modeDePaiement: ModeDePaiement.orangeMoney,
      utilisateurId: "u-1",
    );
    expect(soldeFinal.estSucces, isTrue);
    expect((await service.calculerSoldeClient(client.id)).francs, 0);

    final resumes = await service.listerResumesClients(BOUTIQUE_TEST);
    expect(resumes.single.dettes.single.estSoldee, isTrue);
  });

  test("plafond bloque le vendeur mais autorise avec approbation du gerant", () async {
    final client = (await service.creerClient(
      boutiqueId: BOUTIQUE_TEST,
      nom: "Fatou Ndiaye",
      telephone: "772223344",
      plafondCredit: const Montant(10000),
    )).valeurOuNull!;

    final refus = await service.enregistrerDette(
      boutiqueId: BOUTIQUE_TEST,
      clientId: client.id,
      montant: const Montant(12000),
      roleDemandeur: Role.vendeur,
    );
    expect(refus.erreurOuNull, isA<PlafondCreditDepasse>());

    final autorise = await service.enregistrerDette(
      boutiqueId: BOUTIQUE_TEST,
      clientId: client.id,
      montant: const Montant(12000),
      roleDemandeur: Role.vendeur,
      approuveParGerant: true,
    );
    expect(autorise.estSucces, isTrue);
    expect((await service.calculerSoldeClient(client.id)).francs, 12000);
  });

  test("annulation avec motif obligatoire sans supprimer la dette", () async {
    final client = (await service.creerClient(
      boutiqueId: BOUTIQUE_TEST,
      nom: "Moussa Diop",
      telephone: "773334455",
      plafondCredit: const Montant(50000),
    )).valeurOuNull!;

    final dette = (await service.enregistrerDette(
      boutiqueId: BOUTIQUE_TEST,
      clientId: client.id,
      montant: const Montant(8000),
      roleDemandeur: Role.gerant,
    )).valeurOuNull!;

    final sansMotif = await service.annulerDette(
      detteId: dette.id,
      motif: "   ",
      annuleePar: "gerant-1",
    );
    expect(sansMotif.erreurOuNull, isA<MotifAnnulationRequis>());

    final annule = await service.annulerDette(
      detteId: dette.id,
      motif: "Erreur de saisie client",
      annuleePar: "gerant-1",
    );
    expect(annule.estSucces, isTrue);

    final relue = await depot.trouverDette(dette.id);
    expect(relue, isNotNull);
    expect(relue!.statut, StatutDeDette.annulee);
    expect(relue.motifAnnulation, "Erreur de saisie client");
    expect((await service.calculerSoldeClient(client.id)).francs, 0);
  });

  test("detecte une echeance depassee", () async {
    final client = (await service.creerClient(
      boutiqueId: BOUTIQUE_TEST,
      nom: "Khady Ba",
      telephone: "774445566",
      plafondCredit: const Montant(50000),
    )).valeurOuNull!;

    await service.enregistrerDette(
      boutiqueId: BOUTIQUE_TEST,
      clientId: client.id,
      montant: const Montant(5000),
      roleDemandeur: Role.gerant,
      echeance: horloge.maintenant().subtract(const Duration(days: 1)),
    );

    final resumes = await service.listerResumesClients(BOUTIQUE_TEST);
    expect(resumes.single.aUneEcheanceDepassee, isTrue);
    expect(resumes.single.dettes.single.estEnRetard(horloge.maintenant()), isTrue);
  });
}
