import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/credit/domaine/entites/client_credit.dart";
import "package:go_mystock/fonctionnalites/synchronisation/donnees/chargeur_sauvegarde_locale.dart";
import "package:go_mystock/fonctionnalites/synchronisation/donnees/sauvegarde_et_restauration_firestore.dart";
import "package:go_mystock/fonctionnalites/synchronisation/presentation/carte_de_synchro.dart";
import "package:go_mystock/fonctionnalites/synchronisation/presentation/etat_de_la_synchro_auto.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/mode_de_paiement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/securite/role.dart";

import "../../aide_base_en_memoire.dart";

void main() {
  test("sauvegarde puis restaure la boutique locale pour le gerant", () async {
    final source = creerBaseEnMemoire();
    final cible = creerBaseEnMemoire();
    addTearDown(source.close);
    addTearDown(cible.close);

    await preparerCatalogue(source);
    await source.into(source.lots).insert(
          LotsCompanion.insert(
            id: "l-1",
            declinaisonId: DECLINAISON_TEST,
            numeroDeLot: "L-20270101-01",
            dateDeReception: DateTime.utc(2027, 1, 1, 8),
          ),
        );
    await source.into(source.coutsLots).insert(
          CoutsLotsCompanion.insert(lotId: "l-1", coutUnitaire: 1800),
        );
    await source.into(source.ventes).insert(
          VentesCompanion.insert(
            id: "v-1",
            boutiqueId: BOUTIQUE_TEST,
            emplacementId: EMPLACEMENT_TEST,
            utilisateurId: "u-1",
            creeLe: DateTime.utc(2027, 1, 1, 10),
            sousTotal: 3500,
            remiseMontant: 0,
            total: 3500,
            modeDePaiement: ModeDePaiement.especes,
            statut: StatutDeVente.validee,
          ),
        );
    await source.into(source.clients).insert(
          ClientsCompanion.insert(
            id: "c-1",
            boutiqueId: BOUTIQUE_TEST,
            nom: "Awa",
            telephone: "770000000",
            creeLe: DateTime.utc(2027, 1, 1),
          ),
        );
    await source.into(source.dettes).insert(
          DettesCompanion.insert(
            id: "d-1",
            boutiqueId: BOUTIQUE_TEST,
            clientId: "c-1",
            montantInitial: 2000,
            statut: StatutDeDette.enCours,
            creeLe: DateTime.utc(2027, 1, 1),
          ),
        );
    await source.into(source.paiementsDette).insert(
          PaiementsDetteCompanion.insert(
            id: "pd-1",
            detteId: "d-1",
            montant: 500,
            modeDePaiement: ModeDePaiement.especes,
            utilisateurId: "u-1",
            creeLe: DateTime.utc(2027, 1, 1, 12),
          ),
        );

    final chargeurSource = ChargeurSauvegardeLocale(source);
    final extrait = await chargeurSource.extraire(
      boutiqueId: BOUTIQUE_TEST,
      role: Role.gerant,
    );
    expect(extrait.produits.length, 1);
    expect(extrait.coutsLots.length, 1);

    await cible.into(cible.boutiques).insert(
          BoutiquesCompanion.insert(
            id: BOUTIQUE_TEST,
            nom: "Boutique test",
            creeLe: DateTime.utc(2027, 1, 1),
          ),
        );
    final chargeurCible = ChargeurSauvegardeLocale(cible);
    expect(await chargeurCible.boutiqueEstVide(BOUTIQUE_TEST), isTrue);

    await chargeurCible.appliquer(
      boutiqueId: BOUTIQUE_TEST,
      role: Role.gerant,
      donnees: extrait,
    );
    expect(await chargeurCible.boutiqueEstVide(BOUTIQUE_TEST), isFalse);
    expect((await cible.select(cible.coutsLots).get()).single.coutUnitaire, 1800);
    expect((await cible.select(cible.ventes).get()).length, 1);
    expect((await cible.select(cible.paiementsDette).get()).length, 1);
  });

  test("le vendeur n'extrait ni ne restaure jamais coutsLots", () async {
    final source = creerBaseEnMemoire();
    final cible = creerBaseEnMemoire();
    addTearDown(source.close);
    addTearDown(cible.close);

    await source.into(source.boutiques).insert(
          BoutiquesCompanion.insert(
            id: BOUTIQUE_TEST,
            nom: "Boutique test",
            creeLe: DateTime.utc(2027, 1, 1),
          ),
        );
    await source.into(source.produits).insert(
          ProduitsCompanion.insert(
            id: "p-1",
            boutiqueId: BOUTIQUE_TEST,
            nom: "Riz",
            uniteDeBase: UniteDeBase.gramme,
            creeLe: DateTime.utc(2027, 1, 1),
            modifieLe: DateTime.utc(2027, 1, 1),
          ),
        );
    await source.into(source.declinaisons).insert(
          DeclinaisonsCompanion.insert(
            id: "d-1",
            produitId: "p-1",
            libelle: "Standard",
            prixDeVente: 800,
            creeLe: DateTime.utc(2027, 1, 1),
            modifieLe: DateTime.utc(2027, 1, 1),
          ),
        );
    await source.into(source.lots).insert(
          LotsCompanion.insert(
            id: "l-1",
            declinaisonId: "d-1",
            numeroDeLot: "L-20270101-01",
            dateDeReception: DateTime.utc(2027, 1, 1),
          ),
        );
    await source.into(source.coutsLots).insert(
          CoutsLotsCompanion.insert(lotId: "l-1", coutUnitaire: 600),
        );

    final extraitVendeur = await ChargeurSauvegardeLocale(source).extraire(
      boutiqueId: BOUTIQUE_TEST,
      role: Role.vendeur,
    );
    expect(extraitVendeur.coutsLots, isEmpty);

    await cible.into(cible.boutiques).insert(
          BoutiquesCompanion.insert(
            id: BOUTIQUE_TEST,
            nom: "Boutique test",
            creeLe: DateTime.utc(2027, 1, 1),
          ),
        );
    await ChargeurSauvegardeLocale(cible).appliquer(
      boutiqueId: BOUTIQUE_TEST,
      role: Role.vendeur,
      donnees: const SauvegardeBoutique(
        coutsLots: [{"id": "l-1", "lotId": "l-1", "coutUnitaire": 600}],
      ),
    );
    expect(await cible.select(cible.coutsLots).get(), isEmpty);
  });

  test("libelles clairs pour sauvegarde et hors ligne", () {
    expect(
      CarteDeSynchro.libelleDeLHeure(DateTime.utc(2027, 1, 1, 14, 5)),
      "Sauvegardé à 14 h 05",
    );
    expect(
      CarteDeSynchro.libelleDeLEtat(const EtatDeLaSynchroAuto(estHorsLigne: true)),
      "En attente de connexion",
    );
    expect(
      CarteDeSynchro.libelleDeLHeure(DateTime.utc(2027, 1, 1, 14, 5), horsLigne: true),
      "En attente de connexion",
    );
  });
}
