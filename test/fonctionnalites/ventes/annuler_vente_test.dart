import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/stock/domaine/entites/mouvement_de_stock.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/cas_d_usage/annuler_vente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/demande_d_annulation.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/erreurs_de_vente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/mode_de_paiement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente_consultee.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

import "../../aides/depots_en_memoire.dart";

void main() {
  late DepotDeVentesEnMemoire depot;
  late AnnulerVente cas;

  MouvementDeStock sortie(String id, String lotId, int quantite) {
    return MouvementDeStock.creer(
      id: id,
      boutiqueId: "boutique-1",
      emplacementId: "emplacement-1",
      declinaisonId: "lait",
      lotId: lotId,
      type: TypeDeMouvement.vente,
      variation: Quantite(-quantite),
      horodatage: DateTime.utc(2026, 10, 21, 9),
      utilisateurId: "vendeur-1",
      operationId: "vente-1",
    ).valeurOuNull!;
  }

  DemandeDAnnulation demande({Role role = Role.gerant, String motif = "Erreur de caisse"}) {
    return DemandeDAnnulation(
      venteId: "vente-1",
      utilisateurId: "gerant-1",
      role: role,
      motif: motif,
    );
  }

  setUp(() {
    depot = DepotDeVentesEnMemoire();
    depot.consultees.add(
      VenteConsultee(
        id: "vente-1",
        creeLe: DateTime.utc(2026, 10, 21, 9),
        utilisateurId: "vendeur-1",
        total: const Montant(7000),
        modeDePaiement: ModeDePaiement.especes,
        statut: StatutDeVente.validee,
        lignes: const [],
      ),
    );
    depot.mouvements.addAll([sortie("m1", "A", 2), sortie("m2", "B", 3)]);
    cas = AnnulerVente(
      depotDeVentes: depot,
      horloge: HorlogeFixe(DateTime.utc(2026, 10, 21, 10)),
      generateur: GenerateurSequentiel(),
    );
  });

  group("AnnulerVente", () {
    test("remet chaque lot en stock avec le motif et rend le montant de la vente", () async {
      final resultat = await cas.executer(demande());

      expect(resultat.valeurOuNull, const Montant(7000));
      expect(depot.annulees, ["vente-1"]);
      expect(depot.mouvementsInverses, hasLength(2));
      final premier = depot.mouvementsInverses[0];
      expect(premier.type, TypeDeMouvement.annulationDeVente);
      expect(premier.lotId, "A");
      expect(premier.variation, const Quantite(2));
      expect(premier.motif, "Erreur de caisse");
      expect(premier.utilisateurId, "gerant-1");
      expect(depot.mouvementsInverses[1].lotId, "B");
      expect(depot.mouvementsInverses[1].variation, const Quantite(3));
    });

    test("l'identifiant d'operation est deterministe pour rendre le rejeu inoffensif", () async {
      await cas.executer(demande());
      for (final mouvement in depot.mouvementsInverses) {
        expect(mouvement.operationId, "annulation-vente-1");
      }
    });

    test("un vendeur ne peut pas annuler", () async {
      final resultat = await cas.executer(demande(role: Role.vendeur));
      expect(resultat.erreurOuNull, isA<PermissionRefusee>());
      expect(depot.annulees, isEmpty);
    });

    test("un magasinier ne peut pas annuler", () async {
      final resultat = await cas.executer(demande(role: Role.magasinier));
      expect(resultat.erreurOuNull, isA<PermissionRefusee>());
    });

    test("le motif est obligatoire", () async {
      final resultat = await cas.executer(demande(motif: "   "));
      expect(resultat.erreurOuNull, isA<AnnulationInvalide>());
      expect(depot.annulees, isEmpty);
    });

    test("une vente inconnue est refusee", () async {
      depot.consultees.clear();
      final resultat = await cas.executer(demande());
      expect(resultat.erreurOuNull, isA<VenteIntrouvable>());
    });

    test("une vente deja annulee ne peut pas l'etre deux fois", () async {
      depot.consultees
        ..clear()
        ..add(
          VenteConsultee(
            id: "vente-1",
            creeLe: DateTime.utc(2026, 10, 21, 9),
            utilisateurId: "vendeur-1",
            total: const Montant(7000),
            modeDePaiement: ModeDePaiement.especes,
            statut: StatutDeVente.annulee,
            lignes: const [],
          ),
        );
      final resultat = await cas.executer(demande());
      expect(resultat.erreurOuNull, isA<VenteDejaAnnulee>());
      expect(depot.annulees, isEmpty);
    });

    test("une vente sans sortie de stock est refusee", () async {
      depot.mouvements.clear();
      final resultat = await cas.executer(demande());
      expect(resultat.erreurOuNull, isA<AnnulationInvalide>());
    });
  });
}
