import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/inventaire/domaine/cas_d_usage/enregistrer_inventaire.dart";
import "package:go_mystock/fonctionnalites/inventaire/domaine/entites/erreurs_d_inventaire.dart";
import "package:go_mystock/fonctionnalites/inventaire/domaine/entites/inventaire.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/erreurs_de_stock.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/erreurs_de_vente.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/quantite.dart";

import "../../aides/depots_en_memoire.dart";

LigneDeComptage comptage(String lotId, int quantite, {String declinaison = "A"}) {
  return LigneDeComptage(
    declinaisonId: declinaison,
    lotId: lotId,
    quantiteComptee: Quantite(quantite),
  );
}

DemandeDInventaire demande(
  List<LigneDeComptage> lignes, {
  Role role = Role.magasinier,
  String? note,
}) {
  return DemandeDInventaire(
    inventaireId: "inventaire-1",
    boutiqueId: "boutique-1",
    emplacementId: "emplacement-1",
    utilisateurId: "utilisateur-1",
    role: role,
    lignes: lignes,
    note: note,
  );
}

void main() {
  late DepotDeStockEnMemoire stock;
  late EnregistrerInventaire cas;

  setUp(() {
    stock = DepotDeStockEnMemoire();
    cas = EnregistrerInventaire(
      depotDeStock: stock,
      horloge: HorlogeFixe(DateTime.utc(2026, 10, 18, 9)),
      generateur: GenerateurSequentiel(),
    );
    stock.ajouterLot(declinaisonId: "A", lotId: "A1", stock: 10);
    stock.ajouterLot(declinaisonId: "A", lotId: "A2", stock: 4);
    stock.ajouterLot(declinaisonId: "B", lotId: "B1", stock: 6);
  });

  group("EnregistrerInventaire", () {
    test("un manquant devient un ajustement negatif", () async {
      final resume = (await cas.executer(demande([comptage("A1", 8)]))).valeurOuNull!;
      final mouvement = resume.mouvements.single;
      expect(mouvement.type, TypeDeMouvement.ajustementInventaire);
      expect(mouvement.variation, const Quantite(-2));
      expect(mouvement.lotId, "A1");
      expect(mouvement.operationId, "inventaire-1");
    });

    test("un surplus devient un ajustement positif", () async {
      final resume = (await cas.executer(demande([comptage("A2", 7)]))).valeurOuNull!;
      expect(resume.mouvements.single.variation, const Quantite(3));
    });

    test("un lot sans ecart ne produit aucun mouvement mais figure dans le resume", () async {
      final resume = (await cas.executer(demande([comptage("A1", 10)]))).valeurOuNull!;
      expect(resume.mouvements, isEmpty);
      expect(resume.ecarts.length, 1);
      expect(resume.ecartsNonNuls, isEmpty);
      expect(stock.mouvementsEnregistres, isEmpty);
    });

    test("plusieurs produits, ecarts calcules par lot", () async {
      final resume = (await cas.executer(
        demande([comptage("A1", 9), comptage("A2", 4), comptage("B1", 0, declinaison: "B")]),
      )).valeurOuNull!;
      expect(resume.mouvements.length, 2);
      expect(resume.ecartsNonNuls.map((e) => e.ecart.unites).toList(), [-1, -6]);
      expect(stock.mouvementsEnregistres.length, 2);
    });

    test("le motif porte la note saisie", () async {
      final avec = (await cas.executer(
        demande([comptage("A1", 9)], note: " carton ouvert "),
      )).valeurOuNull!;
      final sans = (await cas.executer(demande([comptage("A2", 3)]))).valeurOuNull!;
      expect(avec.mouvements.single.motif, "ecart d'inventaire : carton ouvert");
      expect(sans.mouvements.single.motif, "ecart d'inventaire");
    });

    test("refuse un lot inconnu, un doublon ou une quantite negative", () async {
      expect((await cas.executer(demande([comptage("Z", 1)]))).erreurOuNull, isA<LotInconnu>());
      expect(
        (await cas.executer(demande([comptage("A1", 1), comptage("A1", 2)]))).erreurOuNull,
        isA<InventaireInvalide>(),
      );
      expect(
        (await cas.executer(demande([comptage("A1", -1)]))).erreurOuNull,
        isA<InventaireInvalide>(),
      );
      expect((await cas.executer(demande([]))).erreurOuNull, isA<InventaireInvalide>());
    });

    test("un lot d'un autre produit est refuse", () async {
      final resultat = await cas.executer(demande([comptage("B1", 1)]));
      expect(resultat.erreurOuNull, isA<LotInconnu>());
    });

    test("le vendeur ne peut pas lancer d'inventaire, le gerant oui", () async {
      expect(
        (await cas.executer(demande([comptage("A1", 9)], role: Role.vendeur))).erreurOuNull,
        isA<PermissionRefusee>(),
      );
      expect(
        (await cas.executer(demande([comptage("A1", 9)], role: Role.gerant))).estSucces,
        isTrue,
      );
    });

    test("une erreur n'ecrit aucun mouvement", () async {
      await cas.executer(demande([comptage("A1", 9), comptage("Z", 1)]));
      expect(stock.mouvementsEnregistres, isEmpty);
    });
  });
}
