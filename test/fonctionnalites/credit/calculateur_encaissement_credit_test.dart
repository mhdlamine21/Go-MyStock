import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/credit/domaine/cas_d_usage/encaisser_avec_credit.dart";
import "package:go_mystock/fonctionnalites/credit/domaine/cas_d_usage/gerer_le_credit.dart";
import "package:go_mystock/fonctionnalites/credit/domaine/entites/client_credit.dart";
import "package:go_mystock/fonctionnalites/credit/domaine/services/calculateur_encaissement_credit.dart";
import "package:go_mystock/fonctionnalites/credit/donnees/depot_de_credit_local.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/mode_de_paiement.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/montant.dart";

import "../../aide_base_en_memoire.dart";
import "../../aides/depots_en_memoire.dart";

void main() {
  const lignes = [
    LigneAEncaisser(declinaisonId: "d-riz", libelle: "Riz", montantLigne: Montant(10000)),
    LigneAEncaisser(declinaisonId: "d-huile", libelle: "Huile", montantLigne: Montant(5000)),
    LigneAEncaisser(declinaisonId: "d-sucre", libelle: "Sucre", montantLigne: Montant(3000)),
  ];

  test("montant recu superieur au total calcule la monnaie a rendre", () {
    final calcul = CalculateurEncaissementCredit.calculer(
      total: const Montant(18000),
      montantRecu: const Montant(20000),
      lignes: lignes,
    );

    expect(calcul.monnaieARendre.francs, 2000);
    expect(calcul.resteAPayer.francs, 0);
    expect(calcul.aUnResteAPayer, isFalse);
    for (final ligne in calcul.repartition) {
      expect(ligne.statut, StatutLignePaiement.payee);
    }
  });

  test("repartit dans l'ordre des articles coches en premier : payee, en partie, a credit", () {
    // Le vendeur coche Huile (5000) puis Sucre (3000) en premier, et le client donne 6500 FCFA
    final calcul = CalculateurEncaissementCredit.calculer(
      total: const Montant(18000),
      montantRecu: const Montant(6500),
      lignes: lignes,
      idsPrioritaires: const ["d-huile", "d-sucre"],
    );

    expect(calcul.monnaieARendre.francs, 0);
    expect(calcul.resteAPayer.francs, 11500);
    expect(calcul.aUnResteAPayer, isTrue);

    final riz = calcul.repartition[0];
    final huile = calcul.repartition[1];
    final sucre = calcul.repartition[2];

    expect(huile.statut, StatutLignePaiement.payee);
    expect(huile.montantPaye.francs, 5000);

    expect(sucre.statut, StatutLignePaiement.enPartie);
    expect(sucre.montantPaye.francs, 1500);
    expect(sucre.resteAPayer.francs, 1500);

    expect(riz.statut, StatutLignePaiement.aCredit);
    expect(riz.montantPaye.francs, 0);
    expect(riz.resteAPayer.francs, 10000);
  });

  group("EncaisserAvecCredit (une seule dette liee a la vente)", () {
    late BaseLocale base;
    late DepotDeCreditLocal depot;
    late GererLeCredit gerer;
    late EncaisserAvecCredit encaisser;

    setUp(() async {
      base = creerBaseEnMemoire();
      await preparerCatalogue(base);
      final horloge = HorlogeFixe(DateTime.utc(2027, 1, 1, 12));
      depot = DepotDeCreditLocal(base);
      gerer = GererLeCredit(
        depot: depot,
        generateur: GenerateurSequentiel(),
        horloge: horloge,
      );
      encaisser = EncaisserAvecCredit(depot: depot, gererLeCredit: gerer);
    });

    tearDown(() async {
      await base.close();
    });

    test("client obligatoire (nom et telephone) s'il reste a payer", () async {
      final refus = await encaisser.verifierOuCreerDette(
        boutiqueId: BOUTIQUE_TEST,
        venteId: "vente-1",
        total: const Montant(18000),
        montantRecu: const Montant(10000),
        lignes: lignes,
        roleDemandeur: Role.vendeur,
        clientNom: "",
        clientTelephone: "",
      );
      expect(refus.erreurOuNull, isA<ClientCreditInvalide>());
    });

    test("cree une seule dette liee a la vente et autorise paiements suivants", () async {
      final ok = await encaisser.verifierOuCreerDette(
        boutiqueId: BOUTIQUE_TEST,
        venteId: "vente-42",
        total: const Montant(18000),
        montantRecu: const Montant(10000),
        lignes: lignes,
        idsPrioritaires: const ["d-huile"],
        roleDemandeur: Role.vendeur,
        clientNom: "Cheikh Diop",
        clientTelephone: "776665544",
        plafondNouveauClient: const Montant(20000),
      );

      expect(ok.estSucces, isTrue);
      final dette = ok.valeurOuNull!.dette!;
      expect(dette.venteId, "vente-42");
      expect(dette.montantInitial.francs, 8000);

      final dettes = await depot.listerToutesLesDettes(BOUTIQUE_TEST);
      expect(dettes.length, 1);

      final paiement = await gerer.enregistrerPaiement(
        detteId: dette.id,
        montant: const Montant(3000),
        modeDePaiement: ModeDePaiement.wave,
        utilisateurId: "u-1",
      );
      expect(paiement.estSucces, isTrue);
      expect((await gerer.calculerSoldeClient(ok.valeurOuNull!.client!.id)).francs, 5000);
    });
  });
}
