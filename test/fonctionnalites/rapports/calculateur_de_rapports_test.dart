import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/rapports/domaine/entites/sortie_perdue.dart";
import "package:go_mystock/fonctionnalites/rapports/domaine/services/calculateur_de_rapports.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/mode_de_paiement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente_consultee.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

final DateTime DEBUT = DateTime.utc(2026, 10, 15);
final DateTime FIN = DateTime.utc(2026, 10, 22);

VenteConsultee vente(
  String id,
  int total, {
  ModeDePaiement mode = ModeDePaiement.especes,
  StatutDeVente statut = StatutDeVente.validee,
  DateTime? creeLe,
}) {
  return VenteConsultee(
    id: id,
    creeLe: creeLe ?? DateTime.utc(2026, 10, 20, 9),
    utilisateurId: "u1",
    total: Montant(total),
    modeDePaiement: mode,
    statut: statut,
    lignes: const [],
  );
}

SortiePerdue sortie(
  String operation,
  String motif,
  int quantite, {
  int? cout = 100,
  int diviseur = 1,
  TypeDeMouvement type = TypeDeMouvement.perte,
}) {
  Montant? coutUnitaire;
  if (cout != null) {
    coutUnitaire = Montant(cout);
  }
  return SortiePerdue(
    operationId: operation,
    type: type,
    motif: motif,
    quantite: Quantite(quantite),
    diviseurDePrix: diviseur,
    coutUnitaire: coutUnitaire,
  );
}

void main() {
  group("CalculateurDeRapports.ventes", () {
    test("additionne les ventes validees et calcule le panier moyen", () {
      final rapport = CalculateurDeRapports.ventes(
        ventes: [vente("a", 3000), vente("b", 2000)],
        debut: DEBUT,
        fin: FIN,
      );
      expect(rapport.nombreDeVentes, 2);
      expect(rapport.total, const Montant(5000));
      expect(rapport.panierMoyen, const Montant(2500));
    });

    test("les ventes annulees sont comptees a part", () {
      final rapport = CalculateurDeRapports.ventes(
        ventes: [vente("a", 3000), vente("b", 900, statut: StatutDeVente.annulee)],
        debut: DEBUT,
        fin: FIN,
      );
      expect(rapport.total, const Montant(3000));
      expect(rapport.nombreAnnulees, 1);
      expect(rapport.totalAnnule, const Montant(900));
    });

    test("la fin est exclue et le debut inclus", () {
      final rapport = CalculateurDeRapports.ventes(
        ventes: [
          vente("debut", 1000, creeLe: DEBUT),
          vente("fin", 5000, creeLe: FIN),
          vente("avant", 7000, creeLe: DEBUT.subtract(const Duration(seconds: 1))),
        ],
        debut: DEBUT,
        fin: FIN,
      );
      expect(rapport.nombreDeVentes, 1);
      expect(rapport.total, const Montant(1000));
    });

    test("repartit par mode de paiement, le plus gros d'abord", () {
      final rapport = CalculateurDeRapports.ventes(
        ventes: [
          vente("a", 1000),
          vente("b", 4000, mode: ModeDePaiement.wave),
          vente("c", 2000, mode: ModeDePaiement.wave),
        ],
        debut: DEBUT,
        fin: FIN,
      );
      expect(rapport.parMode.map((ligne) => ligne.mode).toList(), [
        ModeDePaiement.wave,
        ModeDePaiement.especes,
      ]);
      expect(rapport.parMode.first.total, const Montant(6000));
      expect(rapport.parMode.first.nombre, 2);
    });

    test("sans vente, tout est a zero sans division par zero", () {
      final rapport = CalculateurDeRapports.ventes(ventes: const [], debut: DEBUT, fin: FIN);
      expect(rapport.nombreDeVentes, 0);
      expect(rapport.panierMoyen, Montant.zero);
      expect(rapport.parMode, isEmpty);
    });
  });

  group("CalculateurDeRapports.pertes", () {
    test("regroupe les motifs sans tenir compte des majuscules", () {
      final rapport = CalculateurDeRapports.pertes(
        sorties: [sortie("o1", "Vol", 1), sortie("o2", " vol ", 2)],
        peutVoirLesCouts: true,
      );
      expect(rapport.lignes, hasLength(1));
      expect(rapport.lignes.first.motif, "Vol");
      expect(rapport.lignes.first.nombreDeSorties, 2);
      expect(rapport.lignes.first.valeurDAchat, const Montant(300));
    });

    test("une declaration sur plusieurs lots compte pour une seule sortie", () {
      final rapport = CalculateurDeRapports.pertes(
        sorties: [sortie("o1", "Périmé", 2), sortie("o1", "Périmé", 3)],
        peutVoirLesCouts: true,
      );
      expect(rapport.nombreDeSorties, 1);
      expect(rapport.lignes.first.nombreDeSorties, 1);
      expect(rapport.valeurTotale, const Montant(500));
    });

    test("valorise un poids vendu au kilo avec le diviseur", () {
      final rapport = CalculateurDeRapports.pertes(
        sorties: [sortie("o1", "Cassé", 500, cout: 2000, diviseur: 1000)],
        peutVoirLesCouts: true,
      );
      expect(rapport.valeurTotale, const Montant(1000));
    });

    test("trie par valeur decroissante", () {
      final rapport = CalculateurDeRapports.pertes(
        sorties: [sortie("o1", "Don", 1), sortie("o2", "Vol", 9)],
        peutVoirLesCouts: true,
      );
      expect(rapport.lignes.map((ligne) => ligne.motif).toList(), ["Vol", "Don"]);
    });

    test("un lot sans prix d'achat rend les couts incomplets", () {
      final rapport = CalculateurDeRapports.pertes(
        sorties: [sortie("o1", "Vol", 1, cout: null)],
        peutVoirLesCouts: true,
      );
      expect(rapport.coutsIncomplets, isTrue);
      expect(rapport.valeurTotale, Montant.zero);
    });

    test("sans droit sur les couts, aucune valeur n'est rendue", () {
      final rapport = CalculateurDeRapports.pertes(
        sorties: [sortie("o1", "Vol", 4), sortie("o2", "Vol", 1, cout: null)],
        peutVoirLesCouts: false,
      );
      expect(rapport.valeurTotale, isNull);
      expect(rapport.lignes.first.valeurDAchat, isNull);
      expect(rapport.coutsIncomplets, isFalse);
      expect(rapport.lignes.first.nombreDeSorties, 2);
    });
  });
}
