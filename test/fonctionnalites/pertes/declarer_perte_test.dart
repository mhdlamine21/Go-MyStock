import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/pertes/domaine/cas_d_usage/declarer_perte.dart";
import "package:go_mystock/fonctionnalites/pertes/domaine/entites/demande_de_perte.dart";
import "package:go_mystock/fonctionnalites/pertes/domaine/entites/erreurs_de_perte.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/erreurs_de_stock.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/erreurs_de_vente.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";
import "package:go_mystock/noyau/types/quantite.dart";

import "../../aides/depots_en_memoire.dart";

DemandeDePerte demande(
  int quantite, {
  Role role = Role.magasinier,
  TypeDeMouvement type = TypeDeMouvement.perte,
  String motif = "peremption",
  String? lotId,
}) {
  return DemandeDePerte(
    operationId: "perte-1",
    boutiqueId: "boutique-1",
    emplacementId: "emplacement-1",
    utilisateurId: "utilisateur-1",
    role: role,
    declinaisonId: "A",
    quantite: Quantite(quantite),
    type: type,
    motif: motif,
    lotId: lotId,
  );
}

void main() {
  late DepotDeStockEnMemoire stock;
  late DeclarerPerte cas;

  setUp(() {
    stock = DepotDeStockEnMemoire();
    cas = DeclarerPerte(
      depotDeStock: stock,
      horloge: HorlogeFixe(DateTime.utc(2026, 10, 18, 9)),
      generateur: GenerateurSequentiel(),
    );
    stock.ajouterLot(
      declinaisonId: "A",
      lotId: "vieux",
      stock: 3,
      datePeremption: DateCalendaire(2026, 10, 1),
    );
    stock.ajouterLot(
      declinaisonId: "A",
      lotId: "neuf",
      stock: 10,
      datePeremption: DateCalendaire(2027, 5, 1),
    );
  });

  group("DeclarerPerte", () {
    test("sans lot indique, consomme d'abord le lot expire (fefo)", () async {
      final resultat = await cas.executer(demande(5));
      final mouvements = resultat.valeurOuNull!;
      final parLot = {for (final m in mouvements) m.lotId: m.variation.unites};
      expect(parLot, {"vieux": -3, "neuf": -2});
      expect(mouvements.every((m) => m.type == TypeDeMouvement.perte), isTrue);
      expect(mouvements.every((m) => m.motif == "peremption"), isTrue);
      expect(stock.mouvementsEnregistres.length, 2);
    });

    test("avec un lot indique, ne touche que ce lot", () async {
      final resultat = await cas.executer(demande(4, lotId: "neuf", motif: "vol"));
      final mouvement = resultat.valeurOuNull!.single;
      expect(mouvement.lotId, "neuf");
      expect(mouvement.variation, const Quantite(-4));
    });

    test("casse et don sont acceptes", () async {
      expect((await cas.executer(demande(1, type: TypeDeMouvement.casse))).estSucces, isTrue);
      expect((await cas.executer(demande(1, type: TypeDeMouvement.don))).estSucces, isTrue);
    });

    test("refuse un type qui n'est pas une sortie de perte", () async {
      for (final type in [TypeDeMouvement.vente, TypeDeMouvement.reception]) {
        final resultat = await cas.executer(demande(1, type: type));
        expect(resultat.erreurOuNull, isA<PerteInvalide>());
      }
    });

    test("refuse un motif vide ou une quantite nulle", () async {
      expect((await cas.executer(demande(1, motif: "  "))).erreurOuNull, isA<PerteInvalide>());
      expect((await cas.executer(demande(0))).erreurOuNull, isA<PerteInvalide>());
    });

    test("refuse plus que le stock total ou que le stock du lot", () async {
      final total = await cas.executer(demande(14));
      final lot = await cas.executer(demande(4, lotId: "vieux"));
      expect(total.erreurOuNull, isA<StockInsuffisant>());
      expect(lot.erreurOuNull, isA<StockInsuffisant>());
      expect(stock.mouvementsEnregistres, isEmpty);
    });

    test("refuse un lot inconnu", () async {
      final resultat = await cas.executer(demande(1, lotId: "fantome"));
      expect(resultat.erreurOuNull, isA<LotInconnu>());
    });

    test("le vendeur ne peut pas declarer de perte", () async {
      final resultat = await cas.executer(demande(1, role: Role.vendeur));
      expect(resultat.erreurOuNull, isA<PermissionRefusee>());
    });

    test("le gerant peut declarer une perte", () async {
      expect((await cas.executer(demande(1, role: Role.gerant))).estSucces, isTrue);
    });
  });
}
