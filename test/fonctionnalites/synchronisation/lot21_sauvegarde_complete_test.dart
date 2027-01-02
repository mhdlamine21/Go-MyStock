import "package:drift/drift.dart" show Value;
import "package:drift/native.dart";
import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/credit/domaine/entites/client_credit.dart";
import "package:go_mystock/fonctionnalites/inventaire/domaine/entites/inventaire_programme.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/operation_en_attente.dart";
import "package:go_mystock/fonctionnalites/synchronisation/donnees/chargeur_sauvegarde_locale.dart";
import "package:go_mystock/fonctionnalites/synchronisation/donnees/sauvegarde_et_restauration_firestore.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/mode_de_paiement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/securite/role.dart";

class _StockageMemoire implements StockageSauvegardeFirestore {
  final Map<String, Map<String, Map<String, Object?>>> donnees = {};

  String _cle(String boutiqueId, String collection) => "$boutiqueId/$collection";

  @override
  Future<void> ecrireDansCollection({
    required String boutiqueId,
    required String collection,
    required List<Map<String, Object?>> documents,
  }) async {
    final table = donnees.putIfAbsent(_cle(boutiqueId, collection), () => {});
    for (final doc in documents) {
      final id = doc["id"] as String?;
      if (id == null) {
        continue;
      }
      table[id] = Map<String, Object?>.from(doc);
    }
  }

  @override
  Future<List<Map<String, Object?>>> lireCollection({
    required String boutiqueId,
    required String collection,
  }) async {
    final table = donnees[_cle(boutiqueId, collection)];
    if (table == null) {
      return const [];
    }
    return table.values.map((doc) => Map<String, Object?>.from(doc)).toList();
  }
}

void main() {
  Future<void> remplirBase(BaseLocale base) async {
    final t0 = DateTime.utc(2027, 1, 2, 10, 0);
    await base.into(base.boutiques).insert(
          BoutiquesCompanion.insert(id: "b1", nom: "Boutique Teranga", creeLe: t0),
        );
    await base.into(base.emplacements).insert(
          EmplacementsCompanion.insert(id: "e1", boutiqueId: "b1", nom: "Principal"),
        );
    await base.into(base.reglagesDeBoutique).insert(
          ReglagesDeBoutiqueCompanion.insert(
            boutiqueId: "b1",
            delaiDInactiviteEnMinutes: 5,
            plafondCreditParDefaut: const Value(5000),
            modifieLe: t0,
          ),
        );
    await base.into(base.utilisateurs).insert(
          UtilisateursCompanion.insert(
            id: "u1",
            boutiqueId: "b1",
            nom: "Awa",
            role: Role.gerant,
            creeLe: t0,
            modifieLe: Value(t0),
          ),
        );
    await base.into(base.produits).insert(
          ProduitsCompanion.insert(
            id: "p1",
            boutiqueId: "b1",
            nom: "Riz",
            categorie: const Value("Alimentation"),
            uniteDeBase: UniteDeBase.gramme,
            creePar: const Value("u1"),
            cheminPhoto: const Value("/local/riz.jpg"),
            creeLe: t0,
            modifieLe: t0,
          ),
        );
    await base.into(base.declinaisons).insert(
          DeclinaisonsCompanion.insert(
            id: "d1",
            produitId: "p1",
            libelle: "Standard",
            prixDeVente: 600,
            prixMinimum: const Value(500),
            seuilDAlerte: const Value(5000),
            estParDefaut: const Value(true),
            creeLe: t0,
            modifieLe: t0,
          ),
        );
    await base.into(base.reglagesDeVente).insert(
          ReglagesDeVenteCompanion.insert(
            declinaisonId: "d1",
            unites: "gramme,kilo",
            unitePrix: "kilo",
            aDateExpiration: const Value(true),
          ),
        );
    await base.into(base.conditionnements).insert(
          ConditionnementsCompanion.insert(
            id: "cond1",
            declinaisonId: "d1",
            nom: "Sac 50 kg",
            quantiteEnBase: 50000,
          ),
        );
    await base.into(base.historiquePrix).insert(
          HistoriquePrixCompanion.insert(
            id: "hp1",
            declinaisonId: "d1",
            ancienPrix: 550,
            nouveauPrix: 600,
            modifiePar: const Value("u1"),
            modifieLe: t0,
          ),
        );
    await base.into(base.lots).insert(
          LotsCompanion.insert(
            id: "lot1",
            declinaisonId: "d1",
            numeroDeLot: "L-20270102-01",
            datePeremption: const Value("2027-06-30"),
            dateDeReception: t0,
          ),
        );
    await base.into(base.coutsLots).insert(
          CoutsLotsCompanion.insert(lotId: "lot1", coutUnitaire: 450),
        );
    // reception +20 000 g, vente -5 000 g, perte -2 000 g => stock = 13 000 g
    await base.into(base.mouvementsDeStock).insert(
          MouvementsDeStockCompanion.insert(
            id: "m1",
            boutiqueId: "b1",
            emplacementId: "e1",
            declinaisonId: "d1",
            lotId: const Value("lot1"),
            typeDeMouvement: TypeDeMouvement.reception,
            variation: 20000,
            horodatage: t0,
            utilisateurId: "u1",
            operationId: "op1",
          ),
        );
    await base.into(base.mouvementsDeStock).insert(
          MouvementsDeStockCompanion.insert(
            id: "m2",
            boutiqueId: "b1",
            emplacementId: "e1",
            declinaisonId: "d1",
            lotId: const Value("lot1"),
            typeDeMouvement: TypeDeMouvement.vente,
            variation: -5000,
            horodatage: t0,
            utilisateurId: "u1",
            operationId: "v1",
          ),
        );
    await base.into(base.mouvementsDeStock).insert(
          MouvementsDeStockCompanion.insert(
            id: "m3",
            boutiqueId: "b1",
            emplacementId: "e1",
            declinaisonId: "d1",
            lotId: const Value("lot1"),
            typeDeMouvement: TypeDeMouvement.perte,
            variation: -2000,
            horodatage: t0,
            utilisateurId: "u1",
            operationId: "p1",
            motif: const Value("Casse"),
          ),
        );
    await base.into(base.ventes).insert(
          VentesCompanion.insert(
            id: "v1",
            boutiqueId: "b1",
            emplacementId: "e1",
            utilisateurId: "u1",
            creeLe: t0,
            sousTotal: 3000,
            remiseMontant: 0,
            total: 3000,
            montantRecu: const Value(2400),
            modeDePaiement: ModeDePaiement.especes,
            clientNom: const Value("Amadou"),
            statut: StatutDeVente.validee,
          ),
        );
    await base.into(base.lignesDeVente).insert(
          LignesDeVenteCompanion.insert(
            id: "lv1",
            venteId: "v1",
            declinaisonId: "d1",
            libelle: "Riz",
            quantite: 5000,
            prixUnitaire: 600,
            prixSouhaite: const Value(650),
            diviseurDePrix: const Value(1000),
            totalLigne: 3000,
            montantPaye: const Value(2400),
          ),
        );
    await base.into(base.clotures).insert(
          CloturesCompanion.insert(
            id: "cl1",
            boutiqueId: "b1",
            emplacementId: "e1",
            utilisateurId: "u1",
            jour: "2027-01-02",
            nombreDeVentes: 1,
            totalDesVentes: 2400,
            fondDeCaisse: 10000,
            especesAttendues: 12400,
            especesComptees: 12400,
            creeLe: t0,
          ),
        );
    await base.into(base.clients).insert(
          ClientsCompanion.insert(
            id: "c1",
            boutiqueId: "b1",
            nom: "Amadou",
            telephone: "771234567",
            plafondCredit: const Value(5000),
            creeLe: t0,
          ),
        );
    await base.into(base.dettes).insert(
          DettesCompanion.insert(
            id: "dt1",
            boutiqueId: "b1",
            clientId: "c1",
            venteId: const Value("v1"),
            montantInitial: 600,
            statut: StatutDeDette.enCours,
            creeLe: t0,
          ),
        );
    await base.into(base.paiementsDette).insert(
          PaiementsDetteCompanion.insert(
            id: "pay1",
            detteId: "dt1",
            montant: 200,
            modeDePaiement: ModeDePaiement.especes,
            utilisateurId: "u1",
            creeLe: t0,
          ),
        );
    await base.into(base.planningsDInventaire).insert(
          PlanningsDInventaireCompanion.insert(
            id: "pl1",
            boutiqueId: "b1",
            titre: "Inventaire riz",
            frequence: FrequenceDInventaire.semaine,
            prochaineEcheance: t0,
            creeLe: t0,
          ),
        );
    await base.into(base.sessionsDInventaire).insert(
          SessionsDInventaireCompanion.insert(
            id: "s1",
            boutiqueId: "b1",
            planningId: const Value("pl1"),
            utilisateurId: "u1",
            creeLe: t0,
            statut: StatutDInventaire.valide,
          ),
        );
    await base.into(base.lignesDInventaire).insert(
          LignesDInventaireCompanion.insert(
            id: "li1",
            sessionId: "s1",
            declinaisonId: "d1",
            lotId: "lot1",
            attendu: 13000,
            trouve: 13000,
            conforme: const Value(true),
          ),
        );
  }

  test("aller-retour complet : stock, ventes, pertes, dettes et parametres identiques", () async {
    final source = BaseLocale(NativeDatabase.memory());
    final cible = BaseLocale(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(cible.close);

    await remplirBase(source);

    final stockage = _StockageMemoire();
    final service = ServiceSauvegardeEtRestaurationFirestore(stockage);

    final extrait = await ChargeurSauvegardeLocale(source).extraire(
      boutiqueId: "b1",
      role: Role.gerant,
    );
    // aucune photo locale ni mot de passe/PIN ne partent dans la sauvegarde
    expect(extrait.produits.single.containsKey("cheminPhoto"), isFalse);
    expect(extrait.utilisateurs.single.containsKey("empreinte"), isFalse);
    expect(extrait.utilisateurs.single.containsKey("sel"), isFalse);

    await service.sauvegarder(boutiqueId: "b1", role: Role.gerant, donnees: extrait);

    final restaure = await service.restaurer(boutiqueId: "b1", role: Role.gerant);
    await ChargeurSauvegardeLocale(cible).appliquer(
      boutiqueId: "b1",
      role: Role.gerant,
      donnees: restaure,
    );

    // stock calcule depuis mouvements = 20000 - 5000 - 2000 = 13000
    final mvts = await cible.select(cible.mouvementsDeStock).get();
    var stockTotal = 0;
    var totalPertes = 0;
    for (final m in mvts) {
      stockTotal += m.variation;
      if (m.typeDeMouvement == TypeDeMouvement.perte) {
        totalPertes += m.variation.abs();
      }
    }
    expect(stockTotal, 13000);
    expect(totalPertes, 2000);

    final vente = await cible.select(cible.ventes).getSingle();
    expect(vente.total, 3000);
    expect(vente.montantRecu, 2400);

    final ligneVente = await cible.select(cible.lignesDeVente).getSingle();
    expect(ligneVente.prixSouhaite, 650);
    expect(ligneVente.montantPaye, 2400);

    final dette = await cible.select(cible.dettes).getSingle();
    final paiement = await cible.select(cible.paiementsDette).getSingle();
    expect(dette.venteId, "v1");
    expect(dette.montantInitial - paiement.montant, 400);

    final reglage = await cible.select(cible.reglagesDeBoutique).getSingle();
    expect(reglage.plafondCreditParDefaut, 5000);
    expect((await cible.select(cible.conditionnements).get()).length, 1);
    expect((await cible.select(cible.historiquePrix).get()).length, 1);
    expect((await cible.select(cible.clotures).get()).length, 1);
    expect((await cible.select(cible.planningsDInventaire).get()).length, 1);
    expect((await cible.select(cible.sessionsDInventaire).get()).length, 1);
    expect((await cible.select(cible.lignesDInventaire).get()).length, 1);
    expect((await cible.select(cible.coutsLots).getSingle()).coutUnitaire, 450);
  });

  test("vendeur n'extrait ni ne restaure aucun cout lot", () async {
    final source = BaseLocale(NativeDatabase.memory());
    final cible = BaseLocale(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(cible.close);

    await remplirBase(source);
    final extrait = await ChargeurSauvegardeLocale(source).extraire(
      boutiqueId: "b1",
      role: Role.vendeur,
    );
    expect(extrait.coutsLots, isEmpty);

    await ChargeurSauvegardeLocale(cible).appliquer(
      boutiqueId: "b1",
      role: Role.vendeur,
      donnees: const SauvegardeBoutique(
        coutsLots: [
          {"id": "lot1", "lotId": "lot1", "coutUnitaire": 450},
        ],
      ),
    );
    expect(await cible.select(cible.coutsLots).get(), isEmpty);
  });

  test("ne jamais ecraser une donnee locale plus recente ni une operation non envoyee", () async {
    final local = BaseLocale(NativeDatabase.memory());
    addTearDown(local.close);

    final tAncien = DateTime.utc(2027, 1, 1, 10, 0);
    final tRecent = DateTime.utc(2027, 1, 3, 10, 0);

    await local.into(local.boutiques).insert(
          BoutiquesCompanion.insert(id: "b1", nom: "Ma Boutique", creeLe: tAncien),
        );
    await local.into(local.produits).insert(
          ProduitsCompanion.insert(
            id: "p1",
            boutiqueId: "b1",
            nom: "Riz local récent",
            uniteDeBase: UniteDeBase.gramme,
            cheminPhoto: const Value("/local/photo.jpg"),
            creeLe: tAncien,
            modifieLe: tRecent,
          ),
        );
    await local.into(local.operationsEnAttente).insert(
          OperationsEnAttenteCompanion.insert(
            id: "v-en-attente",
            typeDOperation: TypeDOperation.vente,
            chargeJson: "{}",
            statut: StatutOperation.enAttente,
            creeLe: tRecent,
          ),
        );

    await ChargeurSauvegardeLocale(local).appliquer(
      boutiqueId: "b1",
      role: Role.gerant,
      donnees: SauvegardeBoutique(
        produits: [
          {
            "id": "p1",
            "boutiqueId": "b1",
            "nom": "Riz distant ancien",
            "uniteDeBase": "gramme",
            "estArchive": false,
            "creeLe": tAncien.toIso8601String(),
            "modifieLe": tAncien.toIso8601String(),
          },
        ],
        ventes: [
          {
            "id": "v-en-attente",
            "boutiqueId": "b1",
            "emplacementId": "e1",
            "utilisateurId": "u1",
            "creeLe": tAncien.toIso8601String(),
            "sousTotal": 1000,
            "remiseMontant": 0,
            "total": 1000,
            "modeDePaiement": "especes",
            "statut": "validee",
          },
        ],
      ),
    );

    final produit = await local.select(local.produits).getSingle();
    expect(produit.nom, "Riz local récent");
    expect(produit.cheminPhoto, "/local/photo.jpg");
    expect(await local.select(local.ventes).get(), isEmpty);
  });
}
