import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/rapports/domaine/cas_d_usage/consulter_historique_des_pertes.dart";
import "package:go_mystock/fonctionnalites/rapports/domaine/depots/depot_de_rapports.dart";
import "package:go_mystock/fonctionnalites/rapports/domaine/entites/declaration_de_perte.dart";
import "package:go_mystock/fonctionnalites/rapports/domaine/entites/periode_de_rapport.dart";
import "package:go_mystock/fonctionnalites/rapports/domaine/entites/sortie_perdue.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/erreurs_de_vente.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

class DepotDeDeclarationsEnMemoire implements DepotDeRapports {
  DateTime? debutDemande;
  DateTime? finDemandee;

  final List<DeclarationDePerte> declarations = [
    DeclarationDePerte(
      operationId: "perte-1",
      type: TypeDeMouvement.perte,
      motif: "Vol",
      produitLibelle: "Lait 400 g",
      quantite: const Quantite(2),
      diviseurDePrix: 1,
      declarantNom: "Awa",
      declareLe: DateTime.utc(2026, 10, 20, 9),
      valeurDAchat: const Montant(5000),
    ),
  ];

  @override
  Future<List<SortiePerdue>> sortiesPerdues({
    required String boutiqueId,
    required DateTime debut,
    required DateTime fin,
  }) async {
    return const [];
  }

  @override
  Future<List<DeclarationDePerte>> declarationsDePertes({
    required String boutiqueId,
    required DateTime debut,
    required DateTime fin,
  }) async {
    debutDemande = debut;
    finDemandee = fin;
    return declarations;
  }
}

void main() {
  late DepotDeDeclarationsEnMemoire depot;
  late ConsulterHistoriqueDesPertes cas;

  setUp(() {
    depot = DepotDeDeclarationsEnMemoire();
    cas = ConsulterHistoriqueDesPertes(
      depotDeRapports: depot,
      horloge: HorlogeFixe(DateTime.utc(2026, 10, 22, 9)),
    );
  });

  Future<List<DeclarationDePerte>?> lire(Role role, {
    PeriodeDeRapport periode = PeriodeDeRapport.septJours,
  }) async {
    final resultat = await cas.executer(
      boutiqueId: "boutique-1",
      role: role,
      periode: periode,
    );
    return resultat.valeurOuNull;
  }

  group("ConsulterHistoriqueDesPertes", () {
    test("le gerant et le magasinier voient les declarations et leur valeur", () async {
      for (final role in [Role.gerant, Role.magasinier]) {
        final declarations = await lire(role);
        expect(declarations, hasLength(1));
        expect(declarations!.single.valeurDAchat, const Montant(5000));
      }
    });

    test("le vendeur est refuse", () async {
      final resultat = await cas.executer(
        boutiqueId: "boutique-1",
        role: Role.vendeur,
        periode: PeriodeDeRapport.septJours,
      );
      expect(resultat.erreurOuNull, isA<PermissionRefusee>());
    });

    test("la periode demandee devient des bornes de jours UTC", () async {
      await lire(Role.gerant, periode: PeriodeDeRapport.aujourdhui);
      expect(depot.debutDemande, DateTime.utc(2026, 10, 22));
      expect(depot.finDemandee, DateTime.utc(2026, 10, 23));
    });

    test("sansValeur retire la valeur d'achat et garde le reste", () {
      final retiree = depot.declarations.single.sansValeur();
      expect(retiree.valeurDAchat, isNull);
      expect(retiree.motif, "Vol");
      expect(retiree.declarantNom, "Awa");
    });
  });
}
