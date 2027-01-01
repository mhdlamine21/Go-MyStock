import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/catalogue/donnees/depot_de_produits_local.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/champ_date_expiration.dart";
import "package:go_mystock/fonctionnalites/journal/domaine/entites/entree_de_journal.dart";
import "package:go_mystock/fonctionnalites/journal/donnees/lecteur_de_journal.dart";
import "package:go_mystock/fonctionnalites/reception/domaine/cas_d_usage/recevoir_marchandise.dart";
import "package:go_mystock/fonctionnalites/reception/domaine/entites/demande_de_reception.dart";
import "package:go_mystock/fonctionnalites/reception/domaine/entites/ligne_de_reception.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/lot.dart";
import "package:go_mystock/fonctionnalites/tableau_de_bord/domaine/entites/situation_de_boutique.dart";
import "package:go_mystock/fonctionnalites/tableau_de_bord/domaine/entites/tableau_de_bord.dart";
import "package:go_mystock/fonctionnalites/tableau_de_bord/domaine/services/generateur_de_tableau_de_bord.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

import "../aide_base_en_memoire.dart";
import "../aides/depots_en_memoire.dart";

void main() {
  test("finDuMois calcule le dernier jour exact (bissextile inclus)", () {
    expect(finDuMois(2027, 2), DateCalendaire(2027, 2, 28));
    expect(finDuMois(2028, 2), DateCalendaire(2028, 2, 29));
    expect(finDuMois(2027, 4), DateCalendaire(2027, 4, 30));
    expect(finDuMois(2027, 1), DateCalendaire(2027, 1, 31));
  });

  test("deux lots du meme produit donnent deux alertes distinctes", () {
    final aujourdhui = DateCalendaire(2027, 1, 1);
    final tableau = GenerateurDeTableauDeBord.generer(
      situation: SituationDeBoutique(
        declinaisons: [
          SituationDeDeclinaison(
            declinaisonId: "d1",
            libelle: "Lait",
            stockTotal: const Quantite(15),
            unite: UniteDeBase.piece,
            lots: [
              SituationDeLot(
                lot: Lot(
                  id: "lot-1",
                  declinaisonId: "d1",
                  numeroDeLot: "L-20270101-01",
                  dateDeReception: DateTime.utc(2027, 1, 1),
                  datePeremption: aujourdhui.ajouterJours(2),
                ),
                stock: const Quantite(5),
              ),
              SituationDeLot(
                lot: Lot(
                  id: "lot-2",
                  declinaisonId: "d1",
                  numeroDeLot: "L-20270101-02",
                  dateDeReception: DateTime.utc(2027, 1, 1),
                  datePeremption: aujourdhui.ajouterJours(5),
                ),
                stock: const Quantite(10),
              ),
            ],
          ),
        ],
        ventesDuJour: Montant.zero,
        nombreDeVentesDuJour: 0,
      ),
      aujourdhui: aujourdhui,
      peutVoirLesCouts: true,
    );

    final urgente = tableau.taches.singleWhere((t) => t.type == TypeDeTache.peremptionUrgente);
    expect(urgente.lots.length, 2);
    expect(urgente.lots[0].numeroDeLot, "L-20270101-01");
    expect(urgente.lots[0].reste.unites, 5);
    expect(urgente.lots[1].numeroDeLot, "L-20270101-02");
    expect(urgente.lots[1].reste.unites, 10);
  });

  test("les numeros de lot sont generes automatiquement L-AAAAMMJJ-01, 02", () async {
    final horloge = HorlogeFixe(DateTime.utc(2027, 1, 1, 10));
    final depot = DepotDeReceptionsEnMemoire();
    final recevoir = RecevoirMarchandise(
      depotDeReceptions: depot,
      horloge: horloge,
      generateur: GenerateurSequentiel(),
    );

    final resultat = await recevoir.executer(
      DemandeDeReception(
        receptionId: "rec-1",
        boutiqueId: "b-1",
        emplacementId: "e-1",
        utilisateurId: "u-1",
        role: Role.gerant,
        lignes: const [
          LigneDeReception(
            declinaisonId: "d-1",
            libelle: "Riz",
            nombreDeConditionnements: 10,
            coutUnitaire: Montant(500),
          ),
          LigneDeReception(
            declinaisonId: "d-2",
            libelle: "Sucre",
            nombreDeConditionnements: 5,
            coutUnitaire: Montant(600),
          ),
        ],
      ),
    );

    expect(resultat.valeurOuNull!.lots.map((l) => l.numeroDeLot).toList(), [
      "L-20270101-01",
      "L-20270101-02",
    ]);
  });

  test("le journal affiche l'auteur des nouveaux produits et changements de prix", () async {
    final base = creerBaseEnMemoire();
    addTearDown(base.close);
    final horloge = HorlogeFixe(DateTime.utc(2027, 1, 2, 9));
    final generateur = GenerateurSequentiel();
    final produits = DepotDeProduitsLocal(base, horloge, generateur);
    final lecteur = LecteurDeJournal(base);

    await base.into(base.boutiques).insert(
          BoutiquesCompanion.insert(
            id: "b-1",
            nom: "Boutique",
            creeLe: DateTime.utc(2027, 1, 1),
          ),
        );
    await base.into(base.utilisateurs).insert(
          UtilisateursCompanion.insert(
            id: "u-awa",
            boutiqueId: "b-1",
            nom: "Awa",
            role: Role.gerant,
            creeLe: DateTime.utc(2027, 1, 1),
          ),
        );

    await produits.creerProduitSimple(
      produitId: "p-new",
      declinaisonId: "d-new",
      boutiqueId: "b-1",
      nom: "Huile",
      unite: UniteDeBase.millilitre,
      prixDeVente: const Montant(1200),
      creeLe: DateTime.utc(2027, 1, 2, 9),
      auteurId: "u-awa",
    );
    await produits.modifierProduitSimple(
      declinaisonId: "d-new",
      nom: "Huile",
      prixDeVente: const Montant(1500),
      modifieLe: DateTime.utc(2027, 1, 2, 10),
      auteurId: "u-awa",
    );

    final entrees = await lecteur.lire(boutiqueId: "b-1", role: Role.gerant);
    final ajout = entrees!.singleWhere((e) => e.type == TypeDEntreeJournal.produitAjoute);
    final prix = entrees.singleWhere((e) => e.type == TypeDEntreeJournal.prixChange);
    expect(ajout.personne, "Awa");
    expect(prix.personne, "Awa");
    expect(ajout.utilisateurId, "u-awa");
    expect(prix.utilisateurId, "u-awa");
  });
}
