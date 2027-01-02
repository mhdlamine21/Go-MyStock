import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/reglage_de_vente.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/pertes/domaine/cas_d_usage/declarer_perte.dart";
import "package:go_mystock/fonctionnalites/pertes/domaine/entites/demande_de_perte.dart";
import "package:go_mystock/fonctionnalites/reception/domaine/cas_d_usage/recevoir_marchandise.dart";
import "package:go_mystock/fonctionnalites/reception/domaine/entites/demande_de_reception.dart";
import "package:go_mystock/fonctionnalites/reception/domaine/entites/erreurs_de_reception.dart";
import "package:go_mystock/fonctionnalites/reception/domaine/entites/ligne_de_reception.dart";
import "package:go_mystock/fonctionnalites/reception/donnees/depot_de_receptions_local.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/lot.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/services/tri_des_lots.dart";
import "package:go_mystock/fonctionnalites/stock/donnees/depot_de_stock_local.dart";
import "package:go_mystock/fonctionnalites/stock/donnees/ecriture_des_mouvements.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/ligne_de_panier.dart";
import "package:go_mystock/fonctionnalites/ventes/presentation/bouton_de_prix.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/theme/theme_go_mystock.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";
import "package:go_mystock/noyau/types/unite_de_saisie.dart";

import "../../aide_base_en_memoire.dart";
import "../../aides/depots_en_memoire.dart";

void main() {
  test("les lots sont tries par expiration et le premier valide est a vendre d'abord", () {
    final aujourdhui = DateCalendaire(2027, 1, 1);
    final lotSansDate = LotDisponible(
      lot: Lot(
        id: "sans-date",
        declinaisonId: "d1",
        numeroDeLot: "L0",
        dateDeReception: DateTime.utc(2026, 12, 1),
      ),
      stock: const Quantite(10),
    );
    final lotExpire = LotDisponible(
      lot: Lot(
        id: "expire",
        declinaisonId: "d1",
        numeroDeLot: "L1",
        dateDeReception: DateTime.utc(2026, 11, 1),
        datePeremption: DateCalendaire(2026, 12, 20),
      ),
      stock: const Quantite(5),
    );
    final lotProche = LotDisponible(
      lot: Lot(
        id: "proche",
        declinaisonId: "d1",
        numeroDeLot: "L2",
        dateDeReception: DateTime.utc(2026, 12, 10),
        datePeremption: DateCalendaire(2027, 1, 10),
      ),
      stock: const Quantite(8),
    );
    final lotLointain = LotDisponible(
      lot: Lot(
        id: "lointain",
        declinaisonId: "d1",
        numeroDeLot: "L3",
        dateDeReception: DateTime.utc(2026, 12, 15),
        datePeremption: DateCalendaire(2027, 3, 1),
      ),
      stock: const Quantite(12),
    );

    final tries = trierLotsParExpiration([lotSansDate, lotLointain, lotProche, lotExpire]);
    expect(tries.map((l) => l.lot.id).toList(), ["expire", "proche", "lointain", "sans-date"]);
    expect(identifiantLotAVendreDAbord(tries, aujourdhui), "proche");
  });

  test("la reception refuse un produit sans date si l'expiration est obligatoire", () async {
    final base = creerBaseEnMemoire();
    addTearDown(base.close);
    await preparerCatalogue(base);
    final horloge = HorlogeFixe(DateTime.utc(2027, 1, 1));
    final recevoir = RecevoirMarchandise(
      depotDeReceptions: DepotDeReceptionsLocal(base, horloge),
      horloge: horloge,
      generateur: GenerateurSequentiel(),
    );

    final refus = await recevoir.executer(
      const DemandeDeReception(
        receptionId: "rec-exp-1",
        boutiqueId: BOUTIQUE_TEST,
        emplacementId: EMPLACEMENT_TEST,
        utilisateurId: "utilisateur-1",
        role: Role.gerant,
        lignes: [
          LigneDeReception(
            declinaisonId: DECLINAISON_TEST,
            libelle: "Lait",
            nombreDeConditionnements: 5,
            coutUnitaire: Montant(1000),
            dateExpirationObligatoire: true,
          ),
        ],
      ),
    );
    expect(refus.erreurOuNull, isA<ReceptionInvalide>());

    final succes = await recevoir.executer(
      DemandeDeReception(
        receptionId: "rec-exp-2",
        boutiqueId: BOUTIQUE_TEST,
        emplacementId: EMPLACEMENT_TEST,
        utilisateurId: "utilisateur-1",
        role: Role.gerant,
        lignes: [
          LigneDeReception(
            declinaisonId: DECLINAISON_TEST,
            libelle: "Lait",
            nombreDeConditionnements: 5,
            coutUnitaire: const Montant(1000),
            dateExpirationObligatoire: true,
            datePeremption: DateCalendaire(2027, 6, 1),
          ),
        ],
      ),
    );
    expect(succes.estSucces, isTrue);
  });

  test("retirer un lot expire en perte remet son stock a zero", () async {
    final base = creerBaseEnMemoire();
    addTearDown(base.close);
    await preparerCatalogue(base);
    final horloge = HorlogeFixe(DateTime.utc(2027, 1, 1));
    final stock = DepotDeStockLocal(base, horloge);
    await ajouterLot(base, id: "lot-perime", datePeremption: "2026-12-15");
    await insererMouvements(base, [
      creerMouvement(
        id: "m-entree",
        operationId: "op-entree",
        type: TypeDeMouvement.reception,
        variation: 5,
        lotId: "lot-perime",
      ),
    ]);

    final declarer = DeclarerPerte(
      depotDeStock: stock,
      horloge: horloge,
      generateur: GenerateurSequentiel(),
    );
    final resultat = await declarer.executer(
      const DemandeDePerte(
        operationId: "op-retrait",
        boutiqueId: BOUTIQUE_TEST,
        emplacementId: EMPLACEMENT_TEST,
        utilisateurId: "utilisateur-1",
        role: Role.gerant,
        declinaisonId: DECLINAISON_TEST,
        quantite: Quantite(5),
        type: TypeDeMouvement.perte,
        motif: "Périmé",
      ),
    );
    expect(resultat.estSucces, isTrue);
    final lots = await stock.lotsDisponibles(DECLINAISON_TEST);
    expect(lots.single.stock, Quantite.zero);
  });

  testWidgets("le panier affiche le prix et l'unite choisis (ex. par tonne)", (testeur) async {
    const ligne = LigneDePanier(
      declinaisonId: "riz",
      libelle: "Riz",
      quantite: Quantite(1000000),
      prixUnitaire: Montant(600),
      diviseurDePrix: 1000,
      prixSouhaite: Montant(700),
      unite: UniteDeBase.gramme,
      reglage: ReglageDeVente(unites: [UniteDeSaisie.tonne], unitePrix: UniteDeSaisie.tonne),
    );

    await testeur.pumpWidget(
      MaterialApp(
        theme: ThemeGoMyStock.clair,
        home: Scaffold(body: BoutonDePrix(ligne: ligne, surPrix: (_) {})),
      ),
    );

    expect(find.textContaining("/ t"), findsNWidgets(2));
    expect(find.textContaining("600"), findsOneWidget);
    expect(find.textContaining("000"), findsWidgets);
  });
}
