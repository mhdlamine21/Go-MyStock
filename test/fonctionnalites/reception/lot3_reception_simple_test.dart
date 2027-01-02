import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/reception/domaine/cas_d_usage/recevoir_marchandise.dart";
import "package:go_mystock/fonctionnalites/reception/domaine/entites/demande_de_reception.dart";
import "package:go_mystock/fonctionnalites/reception/domaine/entites/ligne_de_reception.dart";
import "package:go_mystock/fonctionnalites/reception/domaine/services/resume_de_cout.dart";
import "package:go_mystock/fonctionnalites/reception/donnees/depot_de_receptions_local.dart";
import "package:go_mystock/fonctionnalites/stock/donnees/depot_de_stock_local.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/unite_de_saisie.dart";

import "../../aide_base_en_memoire.dart";
import "../../aides/depots_en_memoire.dart";

void main() {
  test("20 tonnes pour 12 000 000 F donnent 600 F par kilo et le bon libelle", () {
    final quantiteEnGrammes = UniteDeSaisie.tonne.enBase("20");
    expect(quantiteEnGrammes, 20000000);

    final coutParKilo = ResumeDeCout.coutUnitaire(
      coutTotal: 12000000,
      quantiteEnBase: quantiteEnGrammes!,
      diviseur: UniteDeSaisie.kilo.facteur,
    );
    expect(coutParKilo, 600);
    expect(
      ResumeDeCout.texte(
        coutUnitaire: coutParKilo,
        prixDeVente: 800,
        uniteDePrix: UniteDeSaisie.kilo,
      ),
      "soit 600 F le kilo · vendu 800 F · gain 200 F",
    );
  });

  test("deux receptions creent deux lots distincts avec leur cout propre", () async {
    final base = creerBaseEnMemoire();
    addTearDown(base.close);
    await preparerCatalogue(base);
    final horloge = HorlogeFixe(DateTime.utc(2027, 1, 1, 10));
    final stock = DepotDeStockLocal(base, horloge);
    final receptions = DepotDeReceptionsLocal(base, horloge);
    final recevoir = RecevoirMarchandise(
      depotDeReceptions: receptions,
      horloge: horloge,
      generateur: GenerateurSequentiel(),
    );

    final r1 = await recevoir.executer(
      const DemandeDeReception(
        receptionId: "rec-1",
        boutiqueId: BOUTIQUE_TEST,
        emplacementId: EMPLACEMENT_TEST,
        utilisateurId: "utilisateur-1",
        role: Role.gerant,
        lignes: [
          LigneDeReception(
            declinaisonId: DECLINAISON_TEST,
            libelle: "Riz",
            nombreDeConditionnements: 10000,
            coutUnitaire: Montant(600),
            diviseurDePrix: 1000,
          ),
        ],
      ),
    );
    final r2 = await recevoir.executer(
      const DemandeDeReception(
        receptionId: "rec-2",
        boutiqueId: BOUTIQUE_TEST,
        emplacementId: EMPLACEMENT_TEST,
        utilisateurId: "utilisateur-1",
        role: Role.gerant,
        lignes: [
          LigneDeReception(
            declinaisonId: DECLINAISON_TEST,
            libelle: "Riz",
            nombreDeConditionnements: 20000,
            coutUnitaire: Montant(650),
            diviseurDePrix: 1000,
          ),
        ],
      ),
    );
    expect(r1.estSucces, isTrue);
    expect(r2.estSucces, isTrue);

    final lots = await stock.lotsDisponibles(DECLINAISON_TEST);
    expect(lots, hasLength(2));
    final couts = await base.select(base.coutsLots).get();
    expect(couts.map((c) => c.coutUnitaire).toSet(), {600, 650});
  });

  test("un seuil d'alerte saisi en tonne se convertit en grammes", () {
    expect(UniteDeSaisie.tonne.enBase("2"), 2000000);
    expect(UniteDeSaisie.tonne.enBase("0,5"), 500000);
  });
}
