import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/credit/domaine/cas_d_usage/enregistrer_vente_avec_credit.dart";
import "package:go_mystock/fonctionnalites/credit/domaine/cas_d_usage/gerer_le_credit.dart";
import "package:go_mystock/fonctionnalites/credit/domaine/entites/client_credit.dart";
import "package:go_mystock/fonctionnalites/credit/donnees/depot_de_credit_local.dart";
import "package:go_mystock/fonctionnalites/credit/donnees/executeur_vente_credit_local.dart";
import "package:go_mystock/fonctionnalites/rapports/domaine/services/calculateur_de_rapports.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/mouvement_de_stock.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/fonctionnalites/stock/donnees/depot_de_stock_local.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/demande_de_vente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/ligne_de_panier.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/mode_de_paiement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente.dart";
import "package:go_mystock/fonctionnalites/ventes/donnees/depot_de_ventes_local.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

import "../../aide_base_en_memoire.dart";
import "../../aides/depots_en_memoire.dart";

class _ExecuteurEnPanne implements ExecuteurVenteCredit {
  _ExecuteurEnPanne(this._base, this._reel);

  final BaseLocale _base;
  final ExecuteurVenteCredit _reel;

  @override
  Future<void> enregistrerAtomiquement({
    required Vente vente,
    required List<MouvementDeStock> mouvements,
    ClientCredit? nouveauClient,
    Dette? nouvelleDette,
  }) async {
    await _base.transaction(() async {
      await _reel.enregistrerAtomiquement(
        vente: vente,
        mouvements: mouvements,
        nouveauClient: nouveauClient,
        nouvelleDette: nouvelleDette,
      );
      throw StateError("panne simulee lors de l'ecriture de la dette");
    });
  }
}

void main() {
  late BaseLocale base;
  late HorlogeFixe horloge;
  late GenerateurSequentiel generateur;
  late DepotDeStockLocal stock;
  late DepotDeCreditLocal credit;
  late DepotDeVentesLocal ventes;
  late GererLeCredit gererCredit;
  late EnregistrerVenteAvecCredit cas;

  setUp(() async {
    base = creerBaseEnMemoire();
    await preparerCatalogue(base);
    await ajouterLot(base, id: "lot-1");
    horloge = HorlogeFixe(DateTime.utc(2027, 1, 2, 10, 0));
    generateur = GenerateurSequentiel();
    stock = DepotDeStockLocal(base, horloge);
    credit = DepotDeCreditLocal(base);
    ventes = DepotDeVentesLocal(base, horloge);
    gererCredit = GererLeCredit(depot: credit, generateur: generateur, horloge: horloge);
    cas = EnregistrerVenteAvecCredit(
      depotDeStock: stock,
      depotDeCredit: credit,
      gererLeCredit: gererCredit,
      executeur: ExecuteurVenteCreditLocal(base, horloge),
      horloge: horloge,
      generateur: generateur,
    );

    await stock.enregistrerOperation(
      operationId: "op-init",
      mouvements: [
        creerMouvement(
          id: "m-init",
          operationId: "op-init",
          type: TypeDeMouvement.reception,
          variation: 20,
          lotId: "lot-1",
        ),
      ],
    );
  });

  tearDown(() async {
    await base.close();
  });

  DemandeDeVente demande({
    String id = "v-1",
    int qte = 1,
    int prix = 1000,
    int? prixMinimum,
    Role role = Role.vendeur,
    String? approbateurId,
  }) {
    return DemandeDeVente(
      venteId: id,
      boutiqueId: BOUTIQUE_TEST,
      emplacementId: EMPLACEMENT_TEST,
      utilisateurId: "u-vendeur",
      role: role,
      approbateurId: approbateurId,
      modeDePaiement: ModeDePaiement.especes,
      lignes: [
        LigneDePanier(
          declinaisonId: DECLINAISON_TEST,
          libelle: "Lait",
          quantite: Quantite(qte),
          prixUnitaire: Montant(prix),
          prixSouhaite: const Montant(1000),
          prixMinimum: prixMinimum == null ? null : Montant(prixMinimum),
        ),
      ],
    );
  }

  test("plafond 0 ou depasse bloque le vendeur sans creer de vente ni de dette", () async {
    final res = await cas.executer(
      demande: demande(),
      montantRecu: const Montant(300),
      clientNom: "Awa",
      clientTelephone: "77 123 45 67",
      plafondParDefaut: Montant.zero,
    );

    expect(res.erreurOuNull, isA<PlafondCreditDepasse>());
    expect(await base.select(base.ventes).get(), isEmpty);
    expect(await base.select(base.dettes).get(), isEmpty);
    expect(await base.select(base.clients).get(), isEmpty);
  });

  test("accord du gerant vaut pour prix minimum, stock et credit : dette bien creee", () async {
    final res = await cas.executer(
      demande: demande(qte: 25, prix: 800, prixMinimum: 900, approbateurId: "u-gerant"),
      montantRecu: const Montant(5000),
      clientNom: "Moussa",
      clientTelephone: "+221 77 999 88 77",
      plafondParDefaut: Montant.zero,
    );

    expect(res.erreurOuNull, isNull);
    final valeur = res.valeurOuNull!;
    expect(valeur.dette, isNotNull);
    expect(valeur.dette!.montantInitial.francs, 15000);
    expect(valeur.resume.vente.argentRecu.francs, 5000);
    expect(valeur.resume.vente.lignes.single.paye.francs, 5000);
    expect((await base.select(base.dettes).get()).length, 1);
  });

  test("panne a l'ecriture de la dette annule toute la transaction", () async {
    final casEnPanne = EnregistrerVenteAvecCredit(
      depotDeStock: stock,
      depotDeCredit: credit,
      gererLeCredit: gererCredit,
      executeur: _ExecuteurEnPanne(base, ExecuteurVenteCreditLocal(base, horloge)),
      horloge: horloge,
      generateur: generateur,
    );

    await expectLater(
      casEnPanne.executer(
        demande: demande(),
        montantRecu: const Montant(400),
        clientNom: "Fatou",
        clientTelephone: "770000001",
        plafondParDefaut: const Montant(10000),
      ),
      throwsStateError,
    );

    expect(await base.select(base.ventes).get(), isEmpty);
    expect(await base.select(base.dettes).get(), isEmpty);
    expect(await base.select(base.clients).get(), isEmpty);
    final lots = await stock.lotsDisponibles(DECLINAISON_TEST);
    expect(lots.single.stock.unites, 20);
  });

  test("paiement partiel : rapports et cloture ne comptent que l'argent recu", () async {
    final res = await cas.executer(
      demande: demande(qte: 3, prix: 1000),
      montantRecu: const Montant(1200),
      clientNom: "Ousmane",
      clientTelephone: "778889900",
      plafondParDefaut: const Montant(10000),
    );
    expect(res.erreurOuNull, isNull);

    final lues = await ventes.ventesDepuis(
      boutiqueId: BOUTIQUE_TEST,
      debut: DateTime.utc(2027, 1, 1),
    );
    expect(lues.single.total.francs, 3000);
    expect(lues.single.argentRecu.francs, 1200);
    expect(lues.single.lignes.single.paye.francs, 1200);

    final rapport = CalculateurDeRapports.ventes(
      ventes: lues,
      debut: DateTime.utc(2027, 1, 1),
      fin: DateTime.utc(2027, 1, 3),
    );
    expect(rapport.total.francs, 1200);
  });
}
