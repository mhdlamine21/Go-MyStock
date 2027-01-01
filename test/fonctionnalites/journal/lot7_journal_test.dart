import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/credit/domaine/entites/client_credit.dart";
import "package:go_mystock/fonctionnalites/journal/domaine/entites/entree_de_journal.dart";
import "package:go_mystock/fonctionnalites/journal/donnees/lecteur_de_journal.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/mode_de_paiement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/securite/role.dart";

import "../../aide_base_en_memoire.dart";

void main() {
  late BaseLocale base;
  late LecteurDeJournal lecteur;

  setUp(() async {
    base = creerBaseEnMemoire();
    await preparerCatalogue(base);
    lecteur = LecteurDeJournal(base);

    // deux personnes
    await base.into(base.utilisateurs).insert(
          UtilisateursCompanion.insert(
            id: "u-gerant",
            boutiqueId: BOUTIQUE_TEST,
            nom: "Awa",
            role: Role.gerant,
            creeLe: DateTime.utc(2026, 9, 1),
          ),
        );
    await base.into(base.utilisateurs).insert(
          UtilisateursCompanion.insert(
            id: "u-vendeur",
            boutiqueId: BOUTIQUE_TEST,
            nom: "Moussa",
            role: Role.vendeur,
            creeLe: DateTime.utc(2026, 9, 1),
          ),
        );

    // prix change
    await base.into(base.historiquePrix).insert(
          HistoriquePrixCompanion.insert(
            id: "hp-1",
            declinaisonId: DECLINAISON_TEST,
            ancienPrix: 3000,
            nouveauPrix: 3500,
            modifieLe: DateTime.utc(2026, 9, 2, 10),
          ),
        );

    // entree de stock
    await base.into(base.mouvementsDeStock).insert(
          MouvementsDeStockCompanion.insert(
            id: "m-entree",
            boutiqueId: BOUTIQUE_TEST,
            emplacementId: EMPLACEMENT_TEST,
            declinaisonId: DECLINAISON_TEST,
            typeDeMouvement: TypeDeMouvement.reception,
            variation: 10,
            horodatage: DateTime.utc(2026, 9, 3, 9),
            utilisateurId: "u-gerant",
            operationId: "op-1",
          ),
        );

    // perte
    await base.into(base.mouvementsDeStock).insert(
          MouvementsDeStockCompanion.insert(
            id: "m-perte",
            boutiqueId: BOUTIQUE_TEST,
            emplacementId: EMPLACEMENT_TEST,
            declinaisonId: DECLINAISON_TEST,
            typeDeMouvement: TypeDeMouvement.perte,
            variation: -2,
            horodatage: DateTime.utc(2026, 9, 4, 15),
            utilisateurId: "u-vendeur",
            operationId: "op-2",
          ),
        );

    // vente
    await base.into(base.ventes).insert(
          VentesCompanion.insert(
            id: "v-1",
            boutiqueId: BOUTIQUE_TEST,
            emplacementId: EMPLACEMENT_TEST,
            utilisateurId: "u-vendeur",
            creeLe: DateTime.utc(2026, 9, 5, 11),
            sousTotal: 7000,
            remiseMontant: 0,
            total: 7000,
            modeDePaiement: ModeDePaiement.especes,
            statut: StatutDeVente.validee,
          ),
        );

    // client, dette et paiement
    await base.into(base.clients).insert(
          ClientsCompanion.insert(
            id: "c-1",
            boutiqueId: BOUTIQUE_TEST,
            nom: "Fatou",
            telephone: "770000000",
            creeLe: DateTime.utc(2026, 9, 1),
          ),
        );
    await base.into(base.dettes).insert(
          DettesCompanion.insert(
            id: "d-1",
            boutiqueId: BOUTIQUE_TEST,
            clientId: "c-1",
            montantInitial: 5000,
            statut: StatutDeDette.enCours,
            creeLe: DateTime.utc(2026, 9, 5, 12),
          ),
        );
    await base.into(base.paiementsDette).insert(
          PaiementsDetteCompanion.insert(
            id: "p-1",
            detteId: "d-1",
            montant: 2000,
            modeDePaiement: ModeDePaiement.especes,
            utilisateurId: "u-gerant",
            creeLe: DateTime.utc(2026, 9, 6, 16),
          ),
        );
  });

  tearDown(() async {
    await base.close();
  });

  test("refuse la lecture au vendeur et au magasinier", () async {
    expect(
      await lecteur.lire(boutiqueId: BOUTIQUE_TEST, role: Role.vendeur),
      isNull,
    );
    expect(
      await lecteur.lire(boutiqueId: BOUTIQUE_TEST, role: Role.magasinier),
      isNull,
    );
  });

  test("rassemble les six types d'actions du plus recent au plus ancien", () async {
    final entrees = await lecteur.lire(boutiqueId: BOUTIQUE_TEST, role: Role.gerant);
    expect(entrees, isNotNull);
    expect(entrees!.length, 6);
    expect(entrees.map((e) => e.type).toList(), [
      TypeDEntreeJournal.paiement,
      TypeDEntreeJournal.vente,
      TypeDEntreeJournal.perte,
      TypeDEntreeJournal.entreeDeStock,
      TypeDEntreeJournal.prixChange,
      TypeDEntreeJournal.produitAjoute,
    ]);
    expect(entrees.first.libelle, "Fatou");
    expect(entrees.first.personne, "Awa");
  });

  test("filtre par type", () async {
    final entrees = await lecteur.lire(
      boutiqueId: BOUTIQUE_TEST,
      role: Role.gerant,
      filtre: const FiltreDeJournal(type: TypeDEntreeJournal.vente),
    );
    expect(entrees!.length, 1);
    expect(entrees.single.personne, "Moussa");
  });

  test("filtre par periode", () async {
    final entrees = await lecteur.lire(
      boutiqueId: BOUTIQUE_TEST,
      role: Role.gerant,
      filtre: FiltreDeJournal(
        debut: DateTime.utc(2026, 9, 4),
        fin: DateTime.utc(2026, 9, 5, 23, 59),
      ),
    );
    expect(entrees!.length, 2);
    expect(entrees.map((e) => e.type).toList(), [
      TypeDEntreeJournal.vente,
      TypeDEntreeJournal.perte,
    ]);
  });

  test("filtre par personne", () async {
    final entrees = await lecteur.lire(
      boutiqueId: BOUTIQUE_TEST,
      role: Role.gerant,
      filtre: const FiltreDeJournal(utilisateurId: "u-vendeur"),
    );
    expect(entrees!.length, 2);
    expect(entrees.every((e) => e.personne == "Moussa"), isTrue);
  });
}
