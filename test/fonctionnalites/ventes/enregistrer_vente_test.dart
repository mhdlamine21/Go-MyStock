import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/cas_d_usage/enregistrer_vente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/demande_de_vente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/erreurs_de_vente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/ligne_de_panier.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/mode_de_paiement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/remise.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

import "../../aides/depots_en_memoire.dart";

LigneDePanier ligne(String declinaisonId, int quantite, {int prix = 1000, int diviseur = 1}) {
  return LigneDePanier(
    declinaisonId: declinaisonId,
    libelle: "produit $declinaisonId",
    quantite: Quantite(quantite),
    prixUnitaire: Montant(prix),
    diviseurDePrix: diviseur,
  );
}

DemandeDeVente demande(
  List<LigneDePanier> lignes, {
  Role role = Role.vendeur,
  Remise? remise,
  String? approbateurId,
  bool derogation = false,
  String? motif,
}) {
  return DemandeDeVente(
    venteId: "vente-1",
    boutiqueId: "boutique-1",
    emplacementId: "emplacement-1",
    utilisateurId: "utilisateur-1",
    role: role,
    lignes: lignes,
    modeDePaiement: ModeDePaiement.especes,
    remise: remise,
    approbateurId: approbateurId,
    derogationLotsExpires: derogation,
    motifDerogation: motif,
  );
}

void main() {
  late DepotDeStockEnMemoire stock;
  late DepotDeVentesEnMemoire ventes;
  late EnregistrerVente cas;

  setUp(() {
    stock = DepotDeStockEnMemoire();
    ventes = DepotDeVentesEnMemoire();
    cas = EnregistrerVente(
      depotDeStock: stock,
      depotDeVentes: ventes,
      horloge: HorlogeFixe(DateTime.utc(2026, 10, 17, 9)),
      generateur: GenerateurSequentiel(),
    );
  });

  group("EnregistrerVente", () {
    test("vente simple : un mouvement negatif lie a l'operation", () async {
      stock.ajouterLot(declinaisonId: "A", lotId: "A1", stock: 10);
      final resultat = await cas.executer(demande([ligne("A", 3, prix: 3500)]));

      final resume = resultat.valeurOuNull!;
      expect(resume.vente.total, const Montant(10500));
      expect(resume.aDesAnomalies, isFalse);
      expect(ventes.mouvements.length, 1);
      expect(ventes.mouvements.single.variation, const Quantite(-3));
      expect(ventes.mouvements.single.type, TypeDeMouvement.vente);
    });

    test("tous les mouvements portent l'identifiant de la vente", () async {
      stock.ajouterLot(declinaisonId: "A", lotId: "A1", stock: 10);
      stock.ajouterLot(declinaisonId: "B", lotId: "B1", stock: 10);
      await cas.executer(demande([ligne("A", 1), ligne("B", 2)]));
      expect(ventes.mouvements.every((m) => m.operationId == "vente-1"), isTrue);
      expect(ventes.mouvements.length, 2);
    });

    test("fefo : le lot qui expire le plus tot part en premier, sur deux lots", () async {
      stock.ajouterLot(
        declinaisonId: "A",
        lotId: "tard",
        stock: 5,
        datePeremption: DateCalendaire(2027, 6, 1),
      );
      stock.ajouterLot(
        declinaisonId: "A",
        lotId: "tot",
        stock: 2,
        datePeremption: DateCalendaire(2026, 11, 1),
      );
      await cas.executer(demande([ligne("A", 4)]));

      final parLot = {for (final m in ventes.mouvements) m.lotId: m.variation.unites};
      expect(parLot["tot"], -2);
      expect(parLot["tard"], -2);
    });

    test("deux lignes sur la meme declinaison voient le stock deja consomme", () async {
      stock.ajouterLot(declinaisonId: "A", lotId: "A1", stock: 5);
      final resultat = await cas.executer(demande([ligne("A", 3), ligne("A", 4)], role: Role.gerant));

      final resume = resultat.valeurOuNull!;
      final variations = ventes.mouvements.map((m) => m.variation.unites).toList();
      expect(variations, [-3, -4]);
      expect(resume.anomalies.length, 1);
      expect(resume.anomalies.single.quantiteManquante, const Quantite(2));
    });

    test("sans aucun lot : la vente passe avec un mouvement sans lot et une anomalie", () async {
      final resultat = await cas.executer(demande([ligne("A", 2)], role: Role.gerant));

      final resume = resultat.valeurOuNull!;
      expect(resume.aDesAnomalies, isTrue);
      expect(ventes.mouvements.single.lotId, isNull);
      expect(ventes.mouvements.single.variation, const Quantite(-2));
    });

    test("un lot expire est bloque pour le vendeur", () async {
      stock.ajouterLot(
        declinaisonId: "A",
        lotId: "vieux",
        stock: 5,
        datePeremption: DateCalendaire(2026, 10, 1),
      );
      final resultat = await cas.executer(demande([ligne("A", 1)]));

      expect(resultat.erreurOuNull, isA<VenteBloqueeParPeremption>());
      expect(ventes.ventes, isEmpty);
    });

    test("le gerant vend un lot expire avec un motif, trace sur le mouvement", () async {
      stock.ajouterLot(
        declinaisonId: "A",
        lotId: "vieux",
        stock: 5,
        datePeremption: DateCalendaire(2026, 10, 1),
      );
      final resultat = await cas.executer(
        demande([ligne("A", 1)], role: Role.gerant, derogation: true, motif: "  accord client  "),
      );

      final resume = resultat.valeurOuNull!;
      expect(resume.vente.motifDerogation, "accord client");
      expect(ventes.mouvements.single.motif, "accord client");
    });

    test("la derogation est refusee au vendeur", () async {
      stock.ajouterLot(declinaisonId: "A", lotId: "A1", stock: 5);
      final resultat = await cas.executer(
        demande([ligne("A", 1)], derogation: true, motif: "urgent"),
      );
      expect(resultat.erreurOuNull, isA<PermissionRefusee>());
    });

    test("la derogation sans motif est refusee", () async {
      stock.ajouterLot(declinaisonId: "A", lotId: "A1", stock: 5);
      final resultat = await cas.executer(
        demande([ligne("A", 1)], role: Role.gerant, derogation: true, motif: "   "),
      );
      expect(resultat.erreurOuNull, isA<DerogationInvalide>());
    });

    test("le magasinier ne peut pas vendre", () async {
      stock.ajouterLot(declinaisonId: "A", lotId: "A1", stock: 5);
      final resultat = await cas.executer(demande([ligne("A", 1)], role: Role.magasinier));
      expect(resultat.erreurOuNull, isA<PermissionRefusee>());
      expect(ventes.ventes, isEmpty);
    });

    test("un panier vide ou une quantite nulle est refuse", () async {
      final vide = await cas.executer(demande([]));
      final nulle = await cas.executer(demande([ligne("A", 0)]));
      expect(vide.erreurOuNull, isA<PanierInvalide>());
      expect(nulle.erreurOuNull, isA<PanierInvalide>());
    });

    test("produit au poids : 2500 g a 1800 F le kilo font 4500 F", () async {
      stock.ajouterLot(declinaisonId: "A", lotId: "A1", stock: 10000);
      final resultat = await cas.executer(demande([ligne("A", 2500, prix: 1800, diviseur: 1000)]));
      expect(resultat.valeurOuNull!.vente.total, const Montant(4500));
    });

    test("remise de 10 % : total 9 450 et remise tracee", () async {
      stock.ajouterLot(declinaisonId: "A", lotId: "A1", stock: 10);
      final resultat = await cas.executer(
        demande([ligne("A", 3, prix: 3500)], remise: const RemiseEnPourcentage(10)),
      );
      final vente = resultat.valeurOuNull!.vente;
      expect(vente.total, const Montant(9450));
      expect(vente.remisePourcentage, 10);
    });

    test("le vendeur ne peut pas depasser le plafond sans approbation", () async {
      stock.ajouterLot(declinaisonId: "A", lotId: "A1", stock: 10);
      final resultat = await cas.executer(
        demande([ligne("A", 1, prix: 1000)], remise: const RemiseEnPourcentage(11)),
      );
      expect(resultat.erreurOuNull, isA<RemiseAuDessusDuPlafond>());
      expect(ventes.ventes, isEmpty);
      expect(ventes.mouvements, isEmpty);
    });

    test("une remise au plafond exact reste permise au vendeur", () async {
      stock.ajouterLot(declinaisonId: "A", lotId: "A1", stock: 10);
      final resultat = await cas.executer(
        demande([ligne("A", 1, prix: 1000)], remise: const RemiseEnMontant(Montant(100))),
      );
      expect(resultat.valeurOuNull!.vente.total, const Montant(900));
    });

    test("une remise au-dessus du plafond passe avec l'approbation d'un gerant", () async {
      stock.ajouterLot(declinaisonId: "A", lotId: "A1", stock: 10);
      final resultat = await cas.executer(
        demande(
          [ligne("A", 1, prix: 1000)],
          remise: const RemiseEnPourcentage(30),
          approbateurId: "gerant-1",
        ),
      );
      expect(resultat.valeurOuNull!.vente.total, const Montant(700));
      expect(resultat.valeurOuNull!.vente.remiseApprouveePar, "gerant-1");
    });

    test("le gerant accorde une grosse remise sans approbation", () async {
      stock.ajouterLot(declinaisonId: "A", lotId: "A1", stock: 10);
      final resultat = await cas.executer(
        demande(
          [ligne("A", 1, prix: 1000)],
          role: Role.gerant,
          remise: const RemiseEnPourcentage(50),
        ),
      );
      expect(resultat.valeurOuNull!.vente.total, const Montant(500));
    });

    test("une remise invalide n'ecrit rien", () async {
      stock.ajouterLot(declinaisonId: "A", lotId: "A1", stock: 10);
      final resultat = await cas.executer(
        demande([ligne("A", 1)], remise: const RemiseEnMontant(Montant(999999))),
      );
      expect(resultat.erreurOuNull, isA<RemiseInvalide>());
      expect(ventes.ventes, isEmpty);
      expect(ventes.mouvements, isEmpty);
    });

    test("la vente est horodatee par l'horloge injectee", () async {
      stock.ajouterLot(declinaisonId: "A", lotId: "A1", stock: 10);
      final resultat = await cas.executer(demande([ligne("A", 1)]));
      expect(resultat.valeurOuNull!.vente.creeLe, DateTime.utc(2026, 10, 17, 9));
    });
  });
}
