import "package:drift/drift.dart" show Value;
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/authentification/donnees/service_biometrie.dart";
import "package:go_mystock/fonctionnalites/authentification/presentation/controleur_de_connexion.dart";
import "package:go_mystock/fonctionnalites/inventaire/domaine/entites/inventaire_programme.dart";
import "package:go_mystock/fonctionnalites/inventaire/donnees/depot_d_inventaires_local.dart";
import "package:go_mystock/fonctionnalites/rapports/domaine/cas_d_usage/consulter_rapports.dart";
import "package:go_mystock/fonctionnalites/rapports/domaine/depots/depot_de_rapports.dart";
import "package:go_mystock/fonctionnalites/rapports/domaine/entites/declaration_de_perte.dart";
import "package:go_mystock/fonctionnalites/rapports/domaine/entites/periode_de_rapport.dart";
import "package:go_mystock/fonctionnalites/rapports/domaine/entites/sortie_perdue.dart";
import "package:go_mystock/fonctionnalites/rapports/donnees/service_demo_et_courbes.dart";
import "package:go_mystock/fonctionnalites/synchronisation/donnees/sauvegarde_et_restauration_firestore.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/mode_de_paiement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente_consultee.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/montant.dart";

import "../../aide_base_en_memoire.dart";
import "../../aides/depots_en_memoire.dart";

class _CapteurToujoursValide implements CapteurBiometrique {
  @override
  Future<bool> estDisponible() async => true;

  @override
  Future<bool> authentifier() async => true;
}

class _StockageCapture implements StockageSauvegardeFirestore {
  final Map<String, List<Map<String, Object?>>> ecritures = {};

  @override
  Future<void> ecrireDansCollection({
    required String boutiqueId,
    required String collection,
    required List<Map<String, Object?>> documents,
  }) async {
    if (documents.isEmpty) {
      return;
    }
    ecritures.putIfAbsent(collection, () => []).addAll(documents);
  }

  @override
  Future<List<Map<String, Object?>>> lireCollection({
    required String boutiqueId,
    required String collection,
  }) async {
    return const [];
  }
}

class _RapportsVide implements DepotDeRapports {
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
    return const [];
  }
}

void main() {
  test("consulter_rapports ne montre au vendeur que ses propres ventes", () async {
    final ventes = DepotDeVentesEnMemoire();
    ventes.consultees.addAll([
      VenteConsultee(
        id: "v1",
        creeLe: DateTime.utc(2027, 1, 2, 9),
        utilisateurId: "u-vendeur-1",
        total: const Montant(3000),
        modeDePaiement: ModeDePaiement.especes,
        statut: StatutDeVente.validee,
        lignes: const [],
      ),
      VenteConsultee(
        id: "v2",
        creeLe: DateTime.utc(2027, 1, 2, 10),
        utilisateurId: "u-vendeur-2",
        total: const Montant(7000),
        modeDePaiement: ModeDePaiement.especes,
        statut: StatutDeVente.validee,
        lignes: const [],
      ),
    ]);
    final cas = ConsulterRapports(
      depotDeVentes: ventes,
      depotDeRapports: _RapportsVide(),
      horloge: HorlogeFixe(DateTime.utc(2027, 1, 2, 12)),
    );
    final res = await cas.executer(
      boutiqueId: "b1",
      role: Role.vendeur,
      utilisateurId: "u-vendeur-1",
      periode: PeriodeDeRapport.septJours,
    );
    expect(res.valeurOuNull?.ventes?.total, const Montant(3000));
    expect(res.valeurOuNull?.ventes?.nombreDeVentes, 1);
    expect(res.valeurOuNull?.pertes, isNull);
  });
  test("un vendeur desactive ne peut pas ouvrir de session par biometrie", () async {
    final base = creerBaseEnMemoire();
    final conteneur = ProviderContainer(
      overrides: [
        fournisseurBaseLocale.overrideWithValue(base),
        fournisseurServiceBiometrie.overrideWithValue(
          ServiceBiometrie(base, _CapteurToujoursValide()),
        ),
      ],
    );
    addTearDown(() async {
      conteneur.dispose();
      await base.close();
    });

    final controleur = conteneur.read(fournisseurControleurDeConnexion.notifier);
    await controleur.demarrer();
    await controleur.configurer(
      nomDeBoutique: "Chez Awa",
      nomDuGerant: "Awa",
      pin: "4827",
    );
    final gerantId = conteneur.read(fournisseurSession)!.utilisateurId;
    await conteneur.read(fournisseurServiceBiometrie).definirPour(gerantId, true);
    conteneur.read(fournisseurSession.notifier).fermer();
    await controleur.demarrer();

    // simule une desactivation arrivee par synchronisation pendant que l'ecran est ouvert
    await (base.update(base.utilisateurs)..where((t) => t.id.equals(gerantId)))
        .write(const UtilisateursCompanion(estActif: Value(false)));

    await controleur.ouvrirParBiometrie();
    expect(conteneur.read(fournisseurSession), isNull);
    expect(conteneur.read(fournisseurControleurDeConnexion).messageDErreur, isNotNull);
  });

  test("un vendeur ne voit que ses propres courbes et pas les pertes", () async {
    final base = creerBaseEnMemoire();
    addTearDown(base.close);
    await preparerCatalogue(base);
    final demo = ServiceDeDemonstration(base);
    await demo.creer(DateTime.utc(2027, 1, 2, 10));

    final lecteur = LecteurDeCourbes(base);
    final courbes = await lecteur.lire(
      boutiqueId: BOUTIQUE_DEMO_ID,
      role: Role.vendeur,
      utilisateurId: "demo-u-vendeur",
    );
    expect(courbes.prixAchatVente, isEmpty);
    expect(courbes.pertesParMotif, isEmpty);
    expect(courbes.ventesParVendeur.length, 1);
    expect(courbes.ventesParVendeur.single.libelle, "Moussa (Démo)");
  });

  test("un vendeur ne voit que les inventaires qui lui sont confies", () async {
    final base = creerBaseEnMemoire();
    addTearDown(base.close);
    await preparerCatalogue(base);
    final horloge = HorlogeFixe(DateTime.utc(2027, 1, 2, 10));
    final depot = DepotDInventairesLocal(base, horloge, GenerateurSequentiel());

    await depot.programmer(
      boutiqueId: BOUTIQUE_TEST,
      role: Role.gerant,
      titre: "Toute l'equipe",
      frequence: FrequenceDInventaire.semaine,
      prochaineEcheance: DateTime.utc(2027, 1, 9),
    );
    await depot.programmer(
      boutiqueId: BOUTIQUE_TEST,
      role: Role.gerant,
      titre: "Vendeur 1",
      frequence: FrequenceDInventaire.semaine,
      prochaineEcheance: DateTime.utc(2027, 1, 10),
      assigneA: "u-vendeur-1",
    );
    await depot.programmer(
      boutiqueId: BOUTIQUE_TEST,
      role: Role.gerant,
      titre: "Vendeur 2",
      frequence: FrequenceDInventaire.semaine,
      prochaineEcheance: DateTime.utc(2027, 1, 11),
      assigneA: "u-vendeur-2",
    );

    final visibles = await depot.listerPlannings(
      boutiqueId: BOUTIQUE_TEST,
      role: Role.vendeur,
      utilisateurId: "u-vendeur-1",
    );
    expect(visibles.map((p) => p.titre).toList(), ["Vendeur 1"]);
  });

  test("la sauvegarde d'un vendeur n'envoie que ce qui lui est autorise", () async {
    final stockage = _StockageCapture();
    final service = ServiceSauvegardeEtRestaurationFirestore(stockage);

    await service.sauvegarder(
      boutiqueId: "b1",
      role: Role.vendeur,
      utilisateurId: "u-vendeur",
      donnees: const SauvegardeBoutique(
        produits: [
          {"id": "p1", "boutiqueId": "b1", "nom": "Riz"},
        ],
        coutsLots: [
          {"id": "l1", "lotId": "l1", "coutUnitaire": 400},
        ],
        mouvements: [
          {
            "id": "m-vente",
            "boutiqueId": "b1",
            "typeDeMouvement": "vente",
            "variation": -2,
            "utilisateurId": "u-vendeur",
          },
          {
            "id": "m-recep",
            "boutiqueId": "b1",
            "typeDeMouvement": "reception",
            "variation": 10,
            "utilisateurId": "u-vendeur",
          },
          {
            "id": "m-pos",
            "boutiqueId": "b1",
            "typeDeMouvement": "vente",
            "variation": 2,
            "utilisateurId": "u-vendeur",
          },
          {
            "id": "m-autre",
            "boutiqueId": "b1",
            "typeDeMouvement": "vente",
            "variation": -1,
            "utilisateurId": "u-autre",
          },
        ],
        clotures: [
          {"id": "cl1", "boutiqueId": "b1", "utilisateurId": "u-vendeur"},
        ],
        sessionsInventaire: [
          {"id": "s1", "boutiqueId": "b1", "utilisateurId": "u-vendeur"},
        ],
        lignesInventaire: [
          {"id": "li1", "sessionId": "s1"},
        ],
        paiementsDette: [
          {"id": "pd1", "detteId": "d1", "montant": 500, "utilisateurId": "u-vendeur"},
          {"id": "pd2", "detteId": "d1", "montant": 500, "utilisateurId": "u-autre"},
        ],
      ),
    );

    expect(stockage.ecritures.containsKey("produits"), isFalse);
    expect(stockage.ecritures.containsKey("couts_lots"), isFalse);
    expect(stockage.ecritures.containsKey("clotures"), isFalse);
    expect(stockage.ecritures.containsKey("sessions_inventaire"), isFalse);
    expect(stockage.ecritures.containsKey("lignes_inventaire"), isFalse);
    expect(stockage.ecritures["mouvements"]?.map((m) => m["id"]).toList(), ["m-vente"]);
    expect(stockage.ecritures["paiements_dette"]?.map((p) => p["id"]).toList(), ["pd1"]);
  });
}
