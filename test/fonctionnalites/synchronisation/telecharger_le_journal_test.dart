import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/catalogue/donnees/depot_de_produits_local.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/cas_d_usage/telecharger_le_journal.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/source_de_journal.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/erreurs_de_telechargement.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/page_de_journal.dart";
import "package:go_mystock/fonctionnalites/synchronisation/donnees/depot_du_journal_recu_local.dart";
import "package:go_mystock/fonctionnalites/synchronisation/donnees/source_de_journal_firestore.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/resultat.dart";

import "../../aide_base_en_memoire.dart";
import "../../aides/depots_en_memoire.dart";

// une reponse scriptee par ressource, dans l'ordre des pages
class SourceScriptee implements SourceDeJournal {
  SourceScriptee(this.pages);

  final Map<RessourceDuJournal, List<Resultat<PageDeJournal>>> pages;
  final List<String> appels = [];
  final Map<RessourceDuJournal, int> position = {};

  @override
  Future<Resultat<PageDeJournal>> lire({
    required RessourceDuJournal ressource,
    required String? curseur,
    required int limite,
  }) async {
    appels.add("${ressource.nomServeur}:${curseur ?? "debut"}");
    final liste = pages[ressource];
    if (liste == null) {
      return const Succes<PageDeJournal>(
        PageDeJournal(documents: [], curseur: null, estComplet: true),
      );
    }
    final indice = position[ressource] ?? 0;
    position[ressource] = indice + 1;
    if (indice >= liste.length) {
      return liste.last;
    }
    return liste[indice];
  }
}

Resultat<PageDeJournal> page(
  List<Map<Object?, Object?>> documents, {
  String? curseur = "2026-10-20T10:00:00.000Z",
  bool estComplet = true,
}) {
  return Succes<PageDeJournal>(
    PageDeJournal(documents: documents, curseur: curseur, estComplet: estComplet),
  );
}

Map<Object?, Object?> lot(String id) {
  return {
    "id": id,
    "declinaisonId": "declinaison-1",
    "numeroDeLot": "L-$id",
    "datePeremption": "2027-03-01",
    "dateDeReception": "2026-10-20T08:00:00.000Z",
  };
}

Map<Object?, Object?> mouvement(String id, int variation, {String boutiqueId = BOUTIQUE_TEST}) {
  var type = "vente";
  if (variation > 0) {
    type = "reception";
  }
  return {
    "id": id,
    "boutiqueId": boutiqueId,
    "emplacementId": EMPLACEMENT_TEST,
    "declinaisonId": "declinaison-1",
    "lotId": "lot-a",
    "typeDeMouvement": type,
    "variation": variation,
    "horodatage": "2026-10-20T08:30:00.000Z",
    "utilisateurId": "utilisateur-2",
    "operationId": "operation-$id",
    "motif": null,
  };
}

Map<Object?, Object?> compte(
  String id, {
  bool estActif = true,
  String modifieLe = "2026-10-20T10:00:00.000Z",
  String boutiqueId = BOUTIQUE_TEST,
}) {
  return {
    "id": id,
    "boutiqueId": boutiqueId,
    "nom": "Moussa",
    "role": "vendeur",
    "estActif": estActif,
    "modifieLe": modifieLe,
  };
}

Map<Object?, Object?> vente(String id) {
  return {
    "id": id,
    "boutiqueId": BOUTIQUE_TEST,
    "emplacementId": EMPLACEMENT_TEST,
    "utilisateurId": "utilisateur-2",
    "creeLe": "2026-10-20T09:00:00.000Z",
    "sousTotal": 7000,
    "remiseMontant": 0,
    "remisePourcentage": null,
    "total": 7000,
    "modeDePaiement": "wave",
    "clientNom": null,
    "statut": "validee",
    "motifDerogation": null,
    "lignes": [
      {
        "id": "ligne-$id",
        "declinaisonId": "declinaison-1",
        "libelle": "Lait en poudre 400 g",
        "quantite": 2,
        "prixUnitaire": 3500,
        "diviseurDePrix": 1,
        "totalLigne": 7000,
      },
    ],
  };
}

void main() {
  late BaseLocale base;
  late DepotDuJournalRecuLocal depot;

  setUp(() async {
    base = creerBaseEnMemoire();
    await preparerCatalogue(base);
    depot = DepotDuJournalRecuLocal(base);
  });

  tearDown(() async {
    await base.close();
  });

  TelechargerLeJournal cas(SourceScriptee source) {
    return TelechargerLeJournal(source: source, depot: depot);
  }

  Future<int> stockDuLait() async {
    final produits = DepotDeProduitsLocal(
      base,
      HorlogeFixe(DateTime.utc(2026, 10, 27)),
      GenerateurSequentiel(),
    );
    final lignes = await produits.listerAvecStock(boutiqueId: BOUTIQUE_TEST);
    return lignes.single.stock.unites;
  }

  group("TelechargerLeJournal", () {
    test("les mouvements des autres telephones rendent le stock juste", () async {
      final source = SourceScriptee({
        RessourceDuJournal.lots: [
          page([lot("lot-a")]),
        ],
        RessourceDuJournal.mouvements: [
          page([mouvement("m1", 24), mouvement("m2", -5)]),
        ],
      });
      final resultat = await cas(source).executer(boutiqueId: BOUTIQUE_TEST, role: Role.gerant);
      final bilan = resultat.valeurOuNull!;
      expect(bilan.lotsRecus, 1);
      expect(bilan.mouvementsRecus, 2);
      expect(await stockDuLait(), 19);
    });

    test("rejouer les memes pages n'ajoute rien et ne double pas le stock", () async {
      Map<RessourceDuJournal, List<Resultat<PageDeJournal>>> pages() => {
            RessourceDuJournal.lots: [page([lot("lot-a")])],
            RessourceDuJournal.mouvements: [page([mouvement("m1", 24)])],
          };
      await cas(SourceScriptee(pages())).executer(boutiqueId: BOUTIQUE_TEST, role: Role.gerant);
      final seconde = await cas(SourceScriptee(pages()))
          .executer(boutiqueId: BOUTIQUE_TEST, role: Role.gerant);
      expect(seconde.valeurOuNull!.lotsRecus, 0);
      expect(seconde.valeurOuNull!.mouvementsRecus, 0);
      expect(await stockDuLait(), 24);
    });

    test("un mouvement peut arriver avant le lot qu'il cite", () async {
      final source = SourceScriptee({
        RessourceDuJournal.mouvements: [
          page([mouvement("m1", -3)]),
        ],
      });
      final resultat = await cas(source).executer(boutiqueId: BOUTIQUE_TEST, role: Role.gerant);
      expect(resultat.valeurOuNull!.mouvementsRecus, 1);
      expect(await stockDuLait(), -3);
    });

    test("une vente recue arrive avec ses lignes", () async {
      final source = SourceScriptee({
        RessourceDuJournal.ventes: [
          page([vente("vente-x")]),
        ],
      });
      final resultat = await cas(source).executer(boutiqueId: BOUTIQUE_TEST, role: Role.vendeur);
      expect(resultat.valeurOuNull!.ventesRecues, 1);
      final lignes = await base.select(base.lignesDeVente).get();
      expect(lignes.single.venteId, "vente-x");
      expect(lignes.single.totalLigne, 7000);
    });

    test("une vente recue garde le gerant qui a approuve sa remise", () async {
      final source = SourceScriptee({
        RessourceDuJournal.ventes: [
          page([
            {...vente("vente-x"), "remiseApprouveePar": "gerant-1"},
          ]),
        ],
      });
      await cas(source).executer(boutiqueId: BOUTIQUE_TEST, role: Role.vendeur);
      final ligne = await base.select(base.ventes).getSingle();
      expect(ligne.remiseApprouveePar, "gerant-1");
    });

    test("une vente deja recue passe a annulee quand le serveur la renvoie annulee", () async {
      await cas(SourceScriptee({
        RessourceDuJournal.ventes: [page([vente("vente-x")])],
      })).executer(boutiqueId: BOUTIQUE_TEST, role: Role.vendeur);
      final annulee = {...vente("vente-x"), "statut": "annulee"};
      await cas(SourceScriptee({
        RessourceDuJournal.ventes: [page([annulee])],
      })).executer(boutiqueId: BOUTIQUE_TEST, role: Role.vendeur);
      final ventes = await base.select(base.ventes).get();
      expect(ventes.single.statut, StatutDeVente.annulee);
      expect(await base.select(base.lignesDeVente).get(), hasLength(1));
    });

    test("une vente annulee ne redevient jamais validee", () async {
      await cas(SourceScriptee({
        RessourceDuJournal.ventes: [page([{...vente("vente-x"), "statut": "annulee"}])],
      })).executer(boutiqueId: BOUTIQUE_TEST, role: Role.vendeur);
      await cas(SourceScriptee({
        RessourceDuJournal.ventes: [page([vente("vente-x")])],
      })).executer(boutiqueId: BOUTIQUE_TEST, role: Role.vendeur);
      final ventes = await base.select(base.ventes).get();
      expect(ventes.single.statut, StatutDeVente.annulee);
    });

    group("utilisateurs", () {
      Future<void> recevoir(List<Map<Object?, Object?>> documents) async {
        await cas(SourceScriptee({
          RessourceDuJournal.utilisateurs: [page(documents)],
        })).executer(boutiqueId: BOUTIQUE_TEST, role: Role.vendeur);
      }

      test("un compte cree ailleurs arrive sans aucun code secret", () async {
        await recevoir([compte("u-2")]);
        final lignes = await (base.select(base.utilisateurs)
              ..where((table) => table.id.equals("u-2")))
            .get();
        expect(lignes.single.nom, "Moussa");
        expect(lignes.single.estActif, isTrue);
        expect(await base.select(base.credentielsLocaux).get(), isEmpty);
      });

      test("une desactivation plus recente s'applique, une plus ancienne est ignoree", () async {
        await recevoir([compte("u-2")]);
        await recevoir([compte("u-2", estActif: false, modifieLe: "2026-10-21T10:00:00.000Z")]);
        await recevoir([compte("u-2", modifieLe: "2026-10-19T10:00:00.000Z")]);
        final ligne = await (base.select(base.utilisateurs)
              ..where((table) => table.id.equals("u-2")))
            .getSingle();
        expect(ligne.estActif, isFalse);
      });

      test("ignore le compte d'une autre boutique", () async {
        await recevoir([compte("u-9", boutiqueId: "autre-boutique")]);
        final lignes = await (base.select(base.utilisateurs)
              ..where((table) => table.id.equals("u-9")))
            .get();
        expect(lignes, isEmpty);
      });
    });

    group("reglages", () {
      Map<Object?, Object?> reglages(String nom, String modifieLe) {
        return {"nomDeBoutique": nom, "modifieLe": modifieLe};
      }

      Future<void> recevoir(Map<Object?, Object?> document) async {
        await cas(SourceScriptee({
          RessourceDuJournal.reglages: [page([document])],
        })).executer(boutiqueId: BOUTIQUE_TEST, role: Role.vendeur);
      }

      Future<String> nom() async {
        final ligne = await (base.select(base.boutiques)
              ..where((table) => table.id.equals(BOUTIQUE_TEST)))
            .getSingle();
        return ligne.nom;
      }

      test("le nom de boutique change ailleurs arrive meme chez un vendeur", () async {
        await recevoir(reglages("Chez Awa", "2026-10-20T10:00:00.000Z"));
        expect(await nom(), "Chez Awa");
      });

      test("une version plus ancienne est ignoree et le delai local est garde", () async {
        await base.into(base.reglagesDeBoutique).insert(
              ReglagesDeBoutiqueCompanion.insert(
                boutiqueId: BOUTIQUE_TEST,
                delaiDInactiviteEnMinutes: 30,
                modifieLe: DateTime.utc(2026, 10, 21),
              ),
            );
        await recevoir(reglages("Ancien nom", "2026-10-20T10:00:00.000Z"));
        expect(await nom(), isNot("Ancien nom"));
        await recevoir(reglages("Nom recent", "2026-10-22T10:00:00.000Z"));
        expect(await nom(), "Nom recent");
        final ligne = await base.select(base.reglagesDeBoutique).getSingle();
        expect(ligne.delaiDInactiviteEnMinutes, 30);
      });

      test("un nom vide recu est ignore", () async {
        await recevoir(reglages("  ", "2026-10-20T10:00:00.000Z"));
        expect(await nom(), "Boutique test");
      });
    });

    test("un document abime est compte et ne bloque pas les suivants", () async {
      final source = SourceScriptee({
        RessourceDuJournal.mouvements: [
          page([
            {"id": "m-casse", "boutiqueId": BOUTIQUE_TEST},
            mouvement("m2", 10),
          ]),
        ],
      });
      final resultat = await cas(source).executer(boutiqueId: BOUTIQUE_TEST, role: Role.gerant);
      expect(resultat.valeurOuNull!.documentsIllisibles, 1);
      expect(resultat.valeurOuNull!.mouvementsRecus, 1);
    });

    test("ignore les mouvements d'une autre boutique", () async {
      final source = SourceScriptee({
        RessourceDuJournal.mouvements: [
          page([mouvement("m1", 10, boutiqueId: "autre")]),
        ],
      });
      final resultat = await cas(source).executer(boutiqueId: BOUTIQUE_TEST, role: Role.gerant);
      expect(resultat.valeurOuNull!.mouvementsRecus, 0);
    });

    test("les couts ne sont demandes qu'aux roles qui voient le prix d'achat", () async {
      final pourVendeur = SourceScriptee({});
      await cas(pourVendeur).executer(boutiqueId: BOUTIQUE_TEST, role: Role.vendeur);
      expect(pourVendeur.appels.any((appel) => appel.startsWith("couts_lots")), isFalse);

      final pourMagasinier = SourceScriptee({
        RessourceDuJournal.coutsDesLots: [
          page([
            {"lotId": "lot-a", "coutUnitaire": 2800},
          ]),
        ],
      });
      final resultat = await cas(pourMagasinier)
          .executer(boutiqueId: BOUTIQUE_TEST, role: Role.magasinier);
      expect(resultat.valeurOuNull!.coutsRecus, 1);
    });

    test("enchaine les pages d'une ressource a partir du curseur", () async {
      final source = SourceScriptee({
        RessourceDuJournal.mouvements: [
          page([mouvement("m1", 10)], curseur: "2026-10-20T10:00:00.000Z", estComplet: false),
          page([mouvement("m2", 5)], curseur: "2026-10-20T11:00:00.000Z"),
        ],
      });
      final resultat = await cas(source).executer(boutiqueId: BOUTIQUE_TEST, role: Role.gerant);
      expect(resultat.valeurOuNull!.mouvementsRecus, 2);
      expect(source.appels, contains("mouvements:2026-10-20T10:00:00.000Z"));
      expect(
        await depot.curseur(BOUTIQUE_TEST, RessourceDuJournal.mouvements),
        "2026-10-20T11:00:00.000Z",
      );
    });

    test("une erreur du serveur garde ce qui est deja applique", () async {
      final source = SourceScriptee({
        RessourceDuJournal.lots: [page([lot("lot-a")])],
        RessourceDuJournal.mouvements: [
          const Echec<PageDeJournal>(ServeurInjoignable("coupure")),
        ],
      });
      final resultat = await cas(source).executer(boutiqueId: BOUTIQUE_TEST, role: Role.gerant);
      expect(resultat.erreurOuNull, isA<ServeurInjoignable>());
      final lots = await base.select(base.lots).get();
      expect(lots.map((l) => l.id), ["lot-a"]);
      expect(await depot.curseur(BOUTIQUE_TEST, RessourceDuJournal.lots), isNotNull);
    });

    test("s'arrete quand le serveur redonne la meme page pleine", () async {
      final source = SourceScriptee({
        RessourceDuJournal.mouvements: [
          page([mouvement("m1", 10)], curseur: "2026-10-20T10:00:00.000Z", estComplet: false),
        ],
      });
      final resultat = await cas(source).executer(boutiqueId: BOUTIQUE_TEST, role: Role.gerant);
      expect(resultat.erreurOuNull, isA<TelechargementSansFin>());
    });
  });

  group("SourceDeJournalFirestore.lireLaReponse", () {
    test("lit une page", () {
      final lue = SourceDeJournalFirestore.lireLaReponse({
        "documents": [
          {"id": "m1"},
        ],
        "curseur": "2026-10-20T10:00:00.000Z",
        "estComplet": true,
      });
      expect(lue.documents, hasLength(1));
      expect(lue.estComplet, isTrue);
    });

    test("refuse une reponse sans liste de documents", () {
      expect(
        () => SourceDeJournalFirestore.lireLaReponse({"curseur": null, "estComplet": true}),
        throwsA(anything),
      );
    });
  });
}
