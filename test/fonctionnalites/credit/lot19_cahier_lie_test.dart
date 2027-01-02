import "package:drift/drift.dart" show Value;
import "package:drift/native.dart";
import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/credit/domaine/entites/client_credit.dart";
import "package:go_mystock/fonctionnalites/credit/domaine/services/repartition_paiements_dette.dart";
import "package:go_mystock/fonctionnalites/credit/donnees/lecteur_detail_dette.dart";
import "package:go_mystock/fonctionnalites/notifications/domaine/services/resume_de_notifications.dart";
import "package:go_mystock/fonctionnalites/synchronisation/donnees/chargeur_sauvegarde_locale.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/mode_de_paiement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

void main() {
  test("repartition des paiements ulterieurs met a jour chaque ligne sans rien effacer", () {
    final lignes = [
      const LigneDeVente(
        id: "l1",
        declinaisonId: "d1",
        libelle: "Lait",
        quantite: Quantite(1),
        prixUnitaire: Montant(600),
        diviseurDePrix: 1,
        totalLigne: Montant(600),
        montantPaye: Montant(600),
        allocations: [],
      ),
      const LigneDeVente(
        id: "l2",
        declinaisonId: "d2",
        libelle: "Sucre",
        quantite: Quantite(1),
        prixUnitaire: Montant(400),
        diviseurDePrix: 1,
        totalLigne: Montant(400),
        montantPaye: Montant(100),
        allocations: [],
      ),
      const LigneDeVente(
        id: "l3",
        declinaisonId: "d3",
        libelle: "Riz",
        quantite: Quantite(1),
        prixUnitaire: Montant(1000),
        diviseurDePrix: 1,
        totalLigne: Montant(1000),
        montantPaye: Montant(0),
        allocations: [],
      ),
    ];

    final res = RepartitionPaiementsDette.calculer(
      lignes: lignes,
      totalVente: const Montant(2000),
      montantRecuInitial: const Montant(700),
      paiementsUlterieurs: const Montant(500),
    );

    // 300 F soldent Sucre, 200 F vont sur Riz (En partie)
    expect(res.lignes[0].statut, "Payée");
    expect(res.lignes[0].montantPayeTotal.francs, 600);
    expect(res.lignes[1].statut, "Payée");
    expect(res.lignes[1].montantPayeInitial.francs, 100);
    expect(res.lignes[1].montantPayeTotal.francs, 400);
    expect(res.lignes[2].statut, "En partie");
    expect(res.lignes[2].montantPayeTotal.francs, 200);
    expect(res.totalPaye.francs, 1200);
    expect(res.resteAPayer.francs, 800);
  });

  test("message WhatsApp poli sans tiret long et lien wa.me normalise", () {
    final msg = RepartitionPaiementsDette.messageRappelWhatsApp(
      nomClient: "Amadou",
      nomBoutique: "Boutique Teranga",
      resteAPayer: const Montant(300),
      echeance: DateTime.utc(2027, 1, 10),
    );
    expect(msg.contains("Bonjour Amadou"), true);
    expect(msg.contains("Boutique Teranga"), true);
    expect(msg.contains("10/01/2027"), true);
    expect(msg.contains("—"), false);
    expect(
      RepartitionPaiementsDette.lienWhatsApp("+221 77 123 45 67"),
      "https://wa.me/221771234567",
    );
  });

  test("notifications echeances credit reservees au gerant", () {
    final notifGerant = ResumeDeNotifications.generer(
      role: Role.gerant,
      lotsExpirant: const [],
      produitsStockBas: const [],
      inventairesAFaire: const [],
      dettesEnRetard: const ["Amadou"],
      dettesProches: const ["Fatou"],
    );
    expect(notifGerant, isNotNull);
    expect(notifGerant!.corps.contains("1 dette(s) en retard"), true);
    expect(notifGerant.corps.contains("1 échéance(s) Lebalma proche(s)"), true);

    final notifVendeur = ResumeDeNotifications.generer(
      role: Role.vendeur,
      lotsExpirant: const [],
      produitsStockBas: const [],
      inventairesAFaire: const [],
      dettesEnRetard: const ["Amadou"],
      dettesProches: const ["Fatou"],
    );
    expect(notifVendeur, isNull);
  });

  test("detail de dette charge la vente, le vendeur et met a jour la facture PDF", () async {
    final base = BaseLocale(NativeDatabase.memory());
    addTearDown(base.close);
    final maintenant = DateTime.utc(2027, 1, 2, 14, 30);

    await base.into(base.boutiques).insert(
          BoutiquesCompanion.insert(
            id: "b1",
            nom: "Boutique Teranga",
            creeLe: maintenant,
          ),
        );
    await base.into(base.emplacements).insert(
          EmplacementsCompanion.insert(
            id: "e1",
            boutiqueId: "b1",
            nom: "Boutique",
          ),
        );
    await base.into(base.utilisateurs).insert(
          UtilisateursCompanion.insert(
            id: "u1",
            boutiqueId: "b1",
            nom: "Moussa",
            role: Role.vendeur,
            creeLe: maintenant,
          ),
        );
    await base.into(base.produits).insert(
          ProduitsCompanion.insert(
            id: "p1",
            boutiqueId: "b1",
            nom: "Sucre",
            uniteDeBase: UniteDeBase.piece,
            creeLe: maintenant,
            modifieLe: maintenant,
          ),
        );
    await base.into(base.declinaisons).insert(
          DeclinaisonsCompanion.insert(
            id: "d1",
            produitId: "p1",
            libelle: "Sucre",
            prixDeVente: 1000,
            creeLe: maintenant,
            modifieLe: maintenant,
          ),
        );
    await base.into(base.ventes).insert(
          VentesCompanion.insert(
            id: "v1",
            boutiqueId: "b1",
            emplacementId: "e1",
            utilisateurId: "u1",
            creeLe: maintenant,
            sousTotal: 1000,
            remiseMontant: 0,
            total: 1000,
            montantRecu: const Value(400),
            modeDePaiement: ModeDePaiement.especes,
            statut: StatutDeVente.validee,
          ),
        );
    await base.into(base.lignesDeVente).insert(
          LignesDeVenteCompanion.insert(
            id: "lv1",
            venteId: "v1",
            declinaisonId: "d1",
            libelle: "Sucre",
            quantite: 1,
            prixUnitaire: 1000,
            totalLigne: 1000,
            montantPaye: const Value(400),
          ),
        );
    await base.into(base.clients).insert(
          ClientsCompanion.insert(
            id: "c1",
            boutiqueId: "b1",
            nom: "Fatou",
            telephone: "771234567",
            creeLe: maintenant,
          ),
        );
    await base.into(base.dettes).insert(
          DettesCompanion.insert(
            id: "dt1",
            boutiqueId: "b1",
            clientId: "c1",
            venteId: const Value("v1"),
            montantInitial: 600,
            statut: StatutDeDette.enCours,
            creeLe: maintenant,
          ),
        );
    await base.into(base.paiementsDette).insert(
          PaiementsDetteCompanion.insert(
            id: "pay1",
            detteId: "dt1",
            montant: 600,
            modeDePaiement: ModeDePaiement.especes,
            utilisateurId: "u1",
            creeLe: maintenant,
          ),
        );

    final resume = ResumeDette(
      dette: Dette(
        id: "dt1",
        boutiqueId: "b1",
        clientId: "c1",
        venteId: "v1",
        montantInitial: const Montant(600),
        statut: StatutDeDette.enCours,
        creeLe: maintenant,
      ),
      client: ClientCredit(
        id: "c1",
        boutiqueId: "b1",
        nom: "Fatou",
        telephone: "771234567",
        plafondCredit: const Montant(5000),
        creeLe: maintenant,
      ),
      paiements: [
        PaiementDette(
          id: "pay1",
          detteId: "dt1",
          montant: const Montant(600),
          modeDePaiement: ModeDePaiement.especes,
          utilisateurId: "u1",
          creeLe: maintenant,
        ),
      ],
    );

    final detail = await LecteurDetailDette(base).chargerPourDette(resume);
    expect(detail, isNotNull);
    expect(detail!.nomVendeur, "Moussa");
    final facture = detail.construireFacture(
      nomClient: "Fatou",
      roleCaissier: "Vendeur",
      formaterUnite: (qte, diviseur) => "${qte.unites}",
    );
    expect(facture.paye.francs, 1000);
    expect(facture.resteAPayer.francs, 0);
    expect(facture.lignes.single.etat, "Payée");

    // verifie aussi que la sauvegarde en ligne inclut clients, dettes et paiements
    final sauvegarde = await ChargeurSauvegardeLocale(base).extraire(
      boutiqueId: "b1",
      role: Role.gerant,
    );
    expect(sauvegarde.clients.length, 1);
    expect(sauvegarde.dettes.length, 1);
    expect(sauvegarde.dettes.single["venteId"], "v1");
    expect(sauvegarde.paiementsDette.length, 1);
  });
}
