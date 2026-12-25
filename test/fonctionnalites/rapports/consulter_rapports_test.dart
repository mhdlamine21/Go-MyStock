import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/rapports/domaine/cas_d_usage/consulter_rapports.dart";
import "package:go_mystock/fonctionnalites/rapports/domaine/depots/depot_de_rapports.dart";
import "package:go_mystock/fonctionnalites/rapports/domaine/entites/periode_de_rapport.dart";
import "package:go_mystock/fonctionnalites/rapports/domaine/entites/rapport.dart";
import "package:go_mystock/fonctionnalites/rapports/domaine/entites/declaration_de_perte.dart";
import "package:go_mystock/fonctionnalites/rapports/domaine/entites/sortie_perdue.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/mode_de_paiement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente_consultee.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

import "../../aides/depots_en_memoire.dart";

class DepotDeRapportsEnMemoire implements DepotDeRapports {
  final List<SortiePerdue> sorties = [];
  DateTime? debutDemande;
  DateTime? finDemandee;

  @override
  Future<List<SortiePerdue>> sortiesPerdues({
    required String boutiqueId,
    required DateTime debut,
    required DateTime fin,
  }) async {
    debutDemande = debut;
    finDemandee = fin;
    return sorties;
  }

  @override
  Future<List<DeclarationDePerte>> declarationsDePertes({
    required String boutiqueId,
    required DateTime debut,
    required DateTime fin,
  }) async {
    return const [];
  }
}

void main() {
  late DepotDeVentesEnMemoire ventes;
  late DepotDeRapportsEnMemoire rapports;
  late ConsulterRapports cas;

  setUp(() {
    ventes = DepotDeVentesEnMemoire();
    rapports = DepotDeRapportsEnMemoire();
    ventes.consultees.add(
      VenteConsultee(
        id: "v1",
        creeLe: DateTime.utc(2026, 10, 21, 9),
        utilisateurId: "u1",
        total: const Montant(4000),
        modeDePaiement: ModeDePaiement.wave,
        statut: StatutDeVente.validee,
        lignes: const [],
      ),
    );
    rapports.sorties.add(
      const SortiePerdue(
        operationId: "o1",
        type: TypeDeMouvement.perte,
        motif: "Vol",
        quantite: Quantite(2),
        diviseurDePrix: 1,
        coutUnitaire: Montant(500),
      ),
    );
    cas = ConsulterRapports(
      depotDeVentes: ventes,
      depotDeRapports: rapports,
      horloge: HorlogeFixe(DateTime.utc(2026, 10, 22, 10)),
    );
  });

  Future<RapportDeBoutique?> consulter(Role role) async {
    final resultat = await cas.executer(
      boutiqueId: "boutique-1",
      role: role,
      periode: PeriodeDeRapport.septJours,
    );
    return resultat.valeurOuNull;
  }

  test("le gerant voit les ventes et les pertes chiffrees", () async {
    final rapport = await consulter(Role.gerant);
    expect(rapport?.ventes?.total, const Montant(4000));
    expect(rapport?.pertes?.valeurTotale, const Montant(1000));
  });

  test("le vendeur voit les ventes mais pas les pertes", () async {
    final rapport = await consulter(Role.vendeur);
    expect(rapport?.ventes, isNotNull);
    expect(rapport?.pertes, isNull);
  });

  test("le magasinier voit les pertes mais pas les ventes", () async {
    final rapport = await consulter(Role.magasinier);
    expect(rapport?.ventes, isNull);
    expect(rapport?.pertes?.valeurTotale, const Montant(1000));
  });

  test("la periode demandee au depot va du premier jour a minuit suivant", () async {
    await consulter(Role.gerant);
    expect(rapports.debutDemande, DateTime.utc(2026, 10, 16));
    expect(rapports.finDemandee, DateTime.utc(2026, 10, 23));
  });

  test("une vente hors periode n'est pas comptee", () async {
    ventes.consultees.add(
      VenteConsultee(
        id: "v0",
        creeLe: DateTime.utc(2026, 10, 1, 9),
        utilisateurId: "u1",
        total: const Montant(9999),
        modeDePaiement: ModeDePaiement.especes,
        statut: StatutDeVente.validee,
        lignes: const [],
      ),
    );
    final rapport = await consulter(Role.gerant);
    expect(rapport?.ventes?.total, const Montant(4000));
  });
}
