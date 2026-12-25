import "dart:convert";

import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/stock/domaine/entites/mouvement_de_stock.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/fonctionnalites/stock/donnees/depot_de_stock_local.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/operation_en_attente.dart";
import "package:go_mystock/fonctionnalites/synchronisation/donnees/file_d_attente_locale.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/cas_d_usage/enregistrer_vente.dart";
import "package:go_mystock/fonctionnalites/ventes/donnees/depot_de_ventes_local.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/demande_de_vente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/ligne_de_panier.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/mode_de_paiement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/remise.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

import "../../aide_base_en_memoire.dart";
import "../../aides/depots_en_memoire.dart";

void main() {
  late BaseLocale base;
  late DepotDeStockLocal depotDeStock;
  late DepotDeVentesLocal depotDeVentes;
  late EnregistrerVente cas;

  DemandeDeVente uneDemande(String venteId, {String? approbateurId, Remise? remise}) {
    return DemandeDeVente(
      venteId: venteId,
      boutiqueId: BOUTIQUE_TEST,
      emplacementId: EMPLACEMENT_TEST,
      utilisateurId: "utilisateur-1",
      role: Role.vendeur,
      lignes: const [
        LigneDePanier(
          declinaisonId: DECLINAISON_TEST,
          libelle: "Lait en poudre 400 g",
          quantite: Quantite(3),
          prixUnitaire: Montant(3500),
        ),
      ],
      modeDePaiement: ModeDePaiement.wave,
      remise: remise,
      approbateurId: approbateurId,
    );
  }

  setUp(() async {
    base = creerBaseEnMemoire();
    await preparerCatalogue(base);
    final horloge = HorlogeFixe(DateTime.utc(2026, 10, 17, 9));
    depotDeStock = DepotDeStockLocal(base, horloge);
    depotDeVentes = DepotDeVentesLocal(base, horloge);
    cas = EnregistrerVente(
      depotDeStock: depotDeStock,
      depotDeVentes: depotDeVentes,
      horloge: horloge,
      generateur: GenerateurSequentiel(),
    );
    await ajouterLot(base, id: "A");
    await depotDeStock.enregistrerOperation(
      operationId: "reception-1",
      mouvements: [
        creerMouvement(
          id: "r1",
          operationId: "reception-1",
          type: TypeDeMouvement.reception,
          variation: 10,
          lotId: "A",
        ),
      ],
    );
  });

  tearDown(() async {
    await base.close();
  });

  group("DepotDeVentesLocal", () {
    test("ecrit la vente, ses lignes, le stock et l'operation ensemble", () async {
      final resultat = await cas.executer(uneDemande("vente-1"));
      expect(resultat.estSucces, isTrue);

      expect(await base.select(base.ventes).get(), hasLength(1));
      expect(await base.select(base.lignesDeVente).get(), hasLength(1));
      expect(await depotDeStock.stockTotal(DECLINAISON_TEST), const Quantite(7));

      final file = FileDAttenteLocale(base);
      expect(await file.nombreEnAttente(), 2);
    });

    test("une remise approuvee garde le gerant dans la vente, l'envoi et la lecture", () async {
      final resultat = await cas.executer(
        uneDemande(
          "vente-1",
          approbateurId: "gerant-1",
          remise: const RemiseEnPourcentage(30),
        ),
      );
      expect(resultat.estSucces, isTrue);
      final ligne = await base.select(base.ventes).getSingle();
      expect(ligne.remiseApprouveePar, "gerant-1");
      final operations = await base.select(base.operationsEnAttente).get();
      final envoyee = operations.firstWhere((o) => o.typeDOperation == TypeDOperation.vente);
      expect(jsonDecode(envoyee.chargeJson)["vente"]["remiseApprouveePar"], "gerant-1");
      final consultees = await depotDeVentes.ventesDepuis(
        boutiqueId: BOUTIQUE_TEST,
        debut: DateTime.utc(2026, 10, 17),
      );
      expect(consultees.single.remiseApprouveePar, "gerant-1");
    });

    test("sans remise au-dessus du plafond, aucun approbateur n'est garde", () async {
      await cas.executer(uneDemande("vente-1", approbateurId: "gerant-1"));
      final ligne = await base.select(base.ventes).getSingle();
      expect(ligne.remiseApprouveePar, isNull);
    });

    test("rejouer la meme vente ne duplique rien", () async {
      await cas.executer(uneDemande("vente-1"));
      await cas.executer(uneDemande("vente-1"));

      expect(await base.select(base.ventes).get(), hasLength(1));
      expect(await depotDeStock.stockTotal(DECLINAISON_TEST), const Quantite(7));
    });

    test("une erreur annule toute la transaction", () async {
      // boutique inconnue : la cle etrangere refuse le mouvement
      final mouvementOrphelin = creerMouvement(
        id: "x1",
        operationId: "vente-3",
        type: TypeDeMouvement.vente,
        variation: -1,
        lotId: "lot-inexistant",
        boutiqueId: "boutique-fantome",
      );
      final vente = Vente(
        id: "vente-3",
        boutiqueId: BOUTIQUE_TEST,
        emplacementId: EMPLACEMENT_TEST,
        utilisateurId: "utilisateur-1",
        creeLe: DateTime.utc(2026, 10, 17, 9),
        lignes: const [],
        sousTotal: const Montant(1000),
        remiseMontant: Montant.zero,
        total: const Montant(1000),
        modeDePaiement: ModeDePaiement.especes,
        statut: StatutDeVente.validee,
      );

      await expectLater(
        depotDeVentes.enregistrerVente(
          vente: vente,
          mouvements: [mouvementOrphelin],
        ),
        throwsA(anything),
      );
      expect(await base.select(base.ventes).get(), isEmpty);
      expect(await FileDAttenteLocale(base).nombreEnAttente(), 1);
    });
  });

  group("DepotDeVentesLocal annulation", () {
    Future<void> annuler(String venteId) async {
      final sorties = await depotDeVentes.mouvementsDeLaVente(venteId);
      final inverses = <MouvementDeStock>[];
      for (final sortie in sorties) {
        inverses.add(
          creerMouvement(
            id: "inv-${sortie.id}",
            operationId: "annulation-$venteId",
            type: TypeDeMouvement.annulationDeVente,
            variation: -sortie.variation.unites,
            lotId: sortie.lotId,
            motif: "Erreur de caisse",
          ),
        );
      }
      await depotDeVentes.enregistrerAnnulation(
        venteId: venteId,
        operationId: "annulation-$venteId",
        mouvements: inverses,
      );
    }

    test("passe la vente a annulee et remet le stock", () async {
      await cas.executer(uneDemande("vente-1"));
      expect(await depotDeStock.stockTotal(DECLINAISON_TEST), const Quantite(7));

      await annuler("vente-1");

      expect(await depotDeStock.stockTotal(DECLINAISON_TEST), const Quantite(10));
      final vente = await depotDeVentes.trouverVente("vente-1");
      expect(vente?.statut, StatutDeVente.annulee);
    });

    test("ajoute une operation de synchro de plus", () async {
      await cas.executer(uneDemande("vente-1"));
      await annuler("vente-1");
      expect(await FileDAttenteLocale(base).nombreEnAttente(), 3);
    });

    test("l'operation envoyee porte l'identifiant de la vente pour changer son statut", () async {
      await cas.executer(uneDemande("vente-1"));
      await annuler("vente-1");
      final operations = await base.select(base.operationsEnAttente).get();
      final annulation = operations.singleWhere(
        (operation) => operation.typeDOperation == TypeDOperation.annulationDeVente,
      );
      expect(annulation.id, "annulation-vente-1");
      final charge = jsonDecode(annulation.chargeJson) as Map<String, Object?>;
      expect(charge["venteId"], "vente-1");
      expect(charge["mouvements"], hasLength(1));
    });

    test("rejouer l'annulation ne remet pas le stock deux fois", () async {
      await cas.executer(uneDemande("vente-1"));
      await annuler("vente-1");
      await annuler("vente-1");
      expect(await depotDeStock.stockTotal(DECLINAISON_TEST), const Quantite(10));
      expect(await FileDAttenteLocale(base).nombreEnAttente(), 3);
    });

    test("mouvementsDeLaVente ne rend que les sorties de cette vente", () async {
      await cas.executer(uneDemande("vente-1"));
      final sorties = await depotDeVentes.mouvementsDeLaVente("vente-1");
      expect(sorties, hasLength(1));
      expect(sorties.first.type, TypeDeMouvement.vente);
      expect(sorties.first.variation, const Quantite(-3));
      expect(await depotDeVentes.mouvementsDeLaVente("autre"), isEmpty);
    });

    test("ventesDepuis rend les ventes du jour, les plus recentes d'abord", () async {
      await cas.executer(uneDemande("vente-1"));
      final ventes = await depotDeVentes.ventesDepuis(
        boutiqueId: BOUTIQUE_TEST,
        debut: DateTime.utc(2026, 10, 17),
      );
      expect(ventes, hasLength(1));
      expect(ventes.first.total, const Montant(10500));
      expect(ventes.first.lignes.first.libelle, "Lait en poudre 400 g");

      final demain = await depotDeVentes.ventesDepuis(
        boutiqueId: BOUTIQUE_TEST,
        debut: DateTime.utc(2026, 10, 18),
      );
      expect(demain, isEmpty);
    });

    test("annuler une vente inconnue echoue", () async {
      expect(
        depotDeVentes.enregistrerAnnulation(
          venteId: "vente-x",
          operationId: "annulation-vente-x",
          mouvements: [
            creerMouvement(
              id: "i1",
              operationId: "annulation-vente-x",
              type: TypeDeMouvement.annulationDeVente,
              variation: 1,
              motif: "test",
            ),
          ],
        ),
        throwsStateError,
      );
    });
  });
}
