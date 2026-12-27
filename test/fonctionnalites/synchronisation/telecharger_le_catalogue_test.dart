import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/cas_d_usage/telecharger_le_catalogue.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/source_de_catalogue.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/erreurs_de_telechargement.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/lot_de_catalogue.dart";
import "package:go_mystock/fonctionnalites/synchronisation/donnees/depot_du_catalogue_recu_local.dart";
import "package:go_mystock/fonctionnalites/synchronisation/donnees/source_de_catalogue_firestore.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/types/resultat.dart";

import "../../aide_base_en_memoire.dart";

class SourceScriptee implements SourceDeCatalogue {
  SourceScriptee(this.reponses);

  final List<Resultat<LotDeCatalogue>> reponses;
  final List<String?> curseursDemandes = [];

  @override
  Future<Resultat<LotDeCatalogue>> lireDepuis({
    required String? curseur,
    required int limite,
  }) async {
    curseursDemandes.add(curseur);
    final position = curseursDemandes.length - 1;
    if (position >= reponses.length) {
      return reponses.last;
    }
    return reponses[position];
  }
}

ProduitRecu produit(
  String id, {
  String nom = "Savon",
  String boutiqueId = BOUTIQUE_TEST,
  bool estArchive = false,
  DateTime? modifieLe,
}) {
  return ProduitRecu(
    id: id,
    boutiqueId: boutiqueId,
    nom: nom,
    unite: UniteDeBase.piece,
    estArchive: estArchive,
    creeLe: DateTime.utc(2026, 10, 1),
    modifieLe: modifieLe ?? DateTime.utc(2026, 10, 1),
  );
}

DeclinaisonRecue declinaison(
  String id,
  String produitId, {
  int prix = 500,
  String? codeBarres,
  DateTime? modifieLe,
}) {
  return DeclinaisonRecue(
    id: id,
    produitId: produitId,
    libelle: "Standard",
    prixDeVente: prix,
    estParDefaut: true,
    estArchive: false,
    codeBarres: codeBarres,
    creeLe: DateTime.utc(2026, 10, 1),
    modifieLe: modifieLe ?? DateTime.utc(2026, 10, 1),
  );
}

Resultat<LotDeCatalogue> lot(
  List<ProduitRecu> produits,
  List<DeclinaisonRecue> declinaisons, {
  String? curseur = "2026-10-01T00:00:00.000Z",
  bool estComplet = true,
}) {
  return Succes<LotDeCatalogue>(
    LotDeCatalogue(
      produits: produits,
      declinaisons: declinaisons,
      curseur: curseur,
      estComplet: estComplet,
    ),
  );
}

void main() {
  late BaseLocale base;
  late DepotDuCatalogueRecuLocal depot;

  setUp(() async {
    base = creerBaseEnMemoire();
    await preparerCatalogue(base);
    depot = DepotDuCatalogueRecuLocal(base);
  });

  tearDown(() async {
    await base.close();
  });

  TelechargerLeCatalogue cas(SourceScriptee source) {
    return TelechargerLeCatalogue(source: source, depot: depot);
  }

  Future<LigneProduit> produitLocal(String id) {
    return (base.select(base.produits)..where((table) => table.id.equals(id))).getSingle();
  }

  Future<LigneDeclinaison> declinaisonLocale(String id) {
    return (base.select(base.declinaisons)..where((table) => table.id.equals(id))).getSingle();
  }

  group("TelechargerLeCatalogue", () {
    test("cree les produits recus et garde le curseur", () async {
      final source = SourceScriptee([
        lot([produit("produit-s")], [declinaison("declinaison-s", "produit-s", codeBarres: "611")]),
      ]);
      final resultat = await cas(source).executer(boutiqueId: BOUTIQUE_TEST, role: Role.vendeur);
      final bilan = resultat.valeurOuNull!;
      expect(bilan.produitsAppliques, 1);
      expect(bilan.declinaisonsAppliquees, 1);
      expect(bilan.nombreDePages, 1);
      expect((await produitLocal("produit-s")).nom, "Savon");
      expect((await declinaisonLocale("declinaison-s")).codeBarres, "611");
      expect(await depot.curseur(BOUTIQUE_TEST), "2026-10-01T00:00:00.000Z");
    });

    test("le telechargement suivant repart du curseur garde", () async {
      final premiere = SourceScriptee([lot([produit("produit-s")], [])]);
      await cas(premiere).executer(boutiqueId: BOUTIQUE_TEST, role: Role.gerant);
      expect(premiere.curseursDemandes, [null]);

      final seconde = SourceScriptee([lot([], [])]);
      await cas(seconde).executer(boutiqueId: BOUTIQUE_TEST, role: Role.gerant);
      expect(seconde.curseursDemandes, ["2026-10-01T00:00:00.000Z"]);
    });

    test("enchaine les pages jusqu'a la derniere", () async {
      final source = SourceScriptee([
        lot([produit("p1")], [], curseur: "2026-10-01T01:00:00.000Z", estComplet: false),
        lot([produit("p2")], [], curseur: "2026-10-01T02:00:00.000Z"),
      ]);
      final resultat = await cas(source).executer(boutiqueId: BOUTIQUE_TEST, role: Role.gerant);
      expect(resultat.valeurOuNull!.nombreDePages, 2);
      expect(source.curseursDemandes, [null, "2026-10-01T01:00:00.000Z"]);
      expect(await depot.curseur(BOUTIQUE_TEST), "2026-10-01T02:00:00.000Z");
    });

    test("une version recue plus recente remplace la locale", () async {
      final source = SourceScriptee([
        lot(
          [produit("produit-1", nom: "Lait 400 g", modifieLe: DateTime.utc(2026, 10, 2))],
          [
            declinaison(
              "declinaison-1",
              "produit-1",
              prix: 3700,
              modifieLe: DateTime.utc(2026, 10, 2),
            ),
          ],
        ),
      ]);
      await cas(source).executer(boutiqueId: BOUTIQUE_TEST, role: Role.magasinier);
      expect((await produitLocal("produit-1")).nom, "Lait 400 g");
      expect((await declinaisonLocale("declinaison-1")).prixDeVente, 3700);
    });

    test("une version locale plus recente ou egale n'est jamais ecrasee", () async {
      final source = SourceScriptee([
        lot(
          [produit("produit-1", nom: "Ancien nom", modifieLe: DateTime.utc(2026, 8, 1))],
          [declinaison("declinaison-1", "produit-1", prix: 1, modifieLe: DateTime.utc(2026, 9, 1))],
        ),
      ]);
      final resultat = await cas(source).executer(boutiqueId: BOUTIQUE_TEST, role: Role.gerant);
      expect(resultat.valeurOuNull!.produitsAppliques, 0);
      expect(resultat.valeurOuNull!.declinaisonsAppliquees, 0);
      expect((await produitLocal("produit-1")).nom, "Lait en poudre 400 g");
    });

    test("ignore les produits d'une autre boutique", () async {
      final source = SourceScriptee([
        lot(
          [produit("produit-x", boutiqueId: "autre-boutique")],
          [declinaison("declinaison-x", "produit-x")],
        ),
      ]);
      final resultat = await cas(source).executer(boutiqueId: BOUTIQUE_TEST, role: Role.gerant);
      expect(resultat.valeurOuNull!.produitsAppliques, 0);
      expect(resultat.valeurOuNull!.declinaisonsAppliquees, 0);
      final presents = await base.select(base.produits).get();
      expect(presents.map((p) => p.id), ["produit-1"]);
    });

    test("signale un code-barres deja porte par un autre produit sans rien perdre", () async {
      final source = SourceScriptee([
        lot(
          [produit("p1"), produit("p2")],
          [
            declinaison("d1", "p1", codeBarres: "611"),
            declinaison("d2", "p2", codeBarres: "611"),
          ],
        ),
      ]);
      final resultat = await cas(source).executer(boutiqueId: BOUTIQUE_TEST, role: Role.gerant);
      expect(resultat.valeurOuNull!.declinaisonsAppliquees, 2);
      expect(resultat.valeurOuNull!.nombreDeCodesEnDouble, 1);
    });

    test("rejouer la meme page ne change rien", () async {
      final page = lot([produit("produit-s")], [declinaison("declinaison-s", "produit-s")]);
      await cas(SourceScriptee([page])).executer(boutiqueId: BOUTIQUE_TEST, role: Role.gerant);
      final resultat = await cas(SourceScriptee([page]))
          .executer(boutiqueId: BOUTIQUE_TEST, role: Role.gerant);
      expect(resultat.valeurOuNull!.produitsAppliques, 0);
      expect(await base.select(base.produits).get(), hasLength(2));
    });

    test("une erreur du serveur garde le curseur et ce qui est deja applique", () async {
      final source = SourceScriptee([
        lot([produit("p1")], [], curseur: "2026-10-01T01:00:00.000Z", estComplet: false),
        const Echec<LotDeCatalogue>(ServeurInjoignable("reseau coupe")),
      ]);
      final resultat = await cas(source).executer(boutiqueId: BOUTIQUE_TEST, role: Role.gerant);
      expect(resultat.erreurOuNull, isA<ServeurInjoignable>());
      expect(await depot.curseur(BOUTIQUE_TEST), "2026-10-01T01:00:00.000Z");
      expect((await produitLocal("p1")).nom, "Savon");
    });

    test("s'arrete quand le serveur redonne la meme page pleine", () async {
      final source = SourceScriptee([
        lot([produit("p1")], [], curseur: "2026-10-01T01:00:00.000Z", estComplet: false),
      ]);
      final resultat = await cas(source).executer(boutiqueId: BOUTIQUE_TEST, role: Role.gerant);
      expect(resultat.erreurOuNull, isA<TelechargementSansFin>());
    });
  });

  group("SourceDeCatalogueFirestore.lireLaReponse", () {
    final json = {
      "produits": [
        {
          "id": "p1",
          "boutiqueId": "boutique-1",
          "nom": "Savon",
          "categorie": null,
          "unite": "piece",
          "estArchive": false,
          "creeLe": "2026-10-18T08:00:00.000Z",
          "modifieLe": "2026-10-18T08:00:00.000Z",
        },
      ],
      "declinaisons": [
        {
          "id": "d1",
          "produitId": "p1",
          "libelle": "Standard",
          "codeBarres": "611",
          "prixDeVente": 500,
          "seuilDAlerte": null,
          "estParDefaut": true,
          "estArchive": false,
          "creeLe": "2026-10-18T08:00:00.000Z",
          "modifieLe": "2026-10-18T08:00:00.000Z",
        },
      ],
      "curseur": "2026-10-18T08:00:00.000Z",
      "estComplet": true,
    };

    test("lit une reponse complete", () {
      final lot = SourceDeCatalogueFirestore.lireLaReponse(json);
      expect(lot.produits.single.nom, "Savon");
      expect(lot.declinaisons.single.prixDeVente, 500);
      expect(lot.declinaisons.single.seuilDAlerte, isNull);
      expect(lot.estComplet, isTrue);
    });

    test("refuse une reponse dont un champ manque", () {
      final abimee = {...json}..remove("estComplet");
      expect(() => SourceDeCatalogueFirestore.lireLaReponse(abimee), throwsA(anything));
    });
  });

  test("le vendeur peut telecharger, le catalogue est le meme pour tous les roles", () async {
    final source = SourceScriptee([lot([], [])]);
    final resultat = await cas(source).executer(boutiqueId: BOUTIQUE_TEST, role: Role.vendeur);
    expect(resultat.estSucces, isTrue);
  });
}
