import "package:drift/drift.dart" show Value;
import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/ventes/domaine/entites/mode_de_paiement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente.dart";
import "package:go_mystock/fonctionnalites/ventes/donnees/lecteur_du_recap.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/securite/role.dart";

import "../../aide_base_en_memoire.dart";

void main() {
  late BaseLocale base;
  final instant = DateTime.utc(2026, 12, 30, 10);
  final debut = DateTime.utc(2026, 12, 30);

  setUp(() async {
    base = creerBaseEnMemoire();
    await preparerCatalogue(base);
    await base.into(base.ventes).insert(
          VentesCompanion.insert(
            id: "v1",
            boutiqueId: BOUTIQUE_TEST,
            emplacementId: "e1",
            utilisateurId: "u1",
            creeLe: instant,
            sousTotal: 900,
            remiseMontant: 0,
            total: 900,
            modeDePaiement: ModeDePaiement.especes,
            statut: StatutDeVente.validee,
          ),
        );
    await base.into(base.lignesDeVente).insert(
          LignesDeVenteCompanion.insert(
            id: "l1",
            venteId: "v1",
            declinaisonId: "d1",
            libelle: "Savon",
            quantite: 1,
            prixUnitaire: 900,
            prixSouhaite: const Value(1000),
            totalLigne: 900,
          ),
        );
  });

  tearDown(() async {
    await base.close();
  });

  Future<BilanDuJour?> lire(Role role) {
    return LecteurDuRecap(base).lire(boutiqueId: BOUTIQUE_TEST, role: role, depuis: debut);
  }

  test("le gerant voit la vente negociee", () async {
    final bilan = await lire(Role.gerant);
    expect(bilan!.recap.ventesNegociees, 1);
    expect(bilan.recap.ecartTotal.francs, 100);
  });

  test("le vendeur ne voit rien", () async {
    expect(await lire(Role.vendeur), isNull);
  });

  test("la vente signalee donne l'article et se filtre", () async {
    final bilan = await lire(Role.gerant);
    final vente = bilan!.ventes.single;
    expect(vente.articles.single.libelle, "Savon");
    expect(vente.vendeur, "Vendeur inconnu");
    expect(vente.correspond(FiltreDuRecap.negociees), true);
    expect(vente.correspond(FiltreDuRecap.aPerte), false);
  });
}
