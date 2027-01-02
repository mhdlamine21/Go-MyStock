import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/inventaire/domaine/cas_d_usage/enregistrer_inventaire.dart";
import "package:go_mystock/fonctionnalites/inventaire/domaine/entites/inventaire_programme.dart";
import "package:go_mystock/fonctionnalites/inventaire/donnees/depot_d_inventaires_local.dart";
import "package:go_mystock/fonctionnalites/stock/donnees/depot_de_stock_local.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";

import "../../aide_base_en_memoire.dart";
import "../../aides/depots_en_memoire.dart";

void main() {
  test("prochaineDateSelonFrequence avance jour, semaine, mois et annee", () {
    final depart = DateTime.utc(2027, 1, 31, 9, 0);
    expect(
      prochaineDateSelonFrequence(depart, FrequenceDInventaire.jour),
      DateTime.utc(2027, 2, 1, 9, 0),
    );
    expect(
      prochaineDateSelonFrequence(depart, FrequenceDInventaire.semaine),
      DateTime.utc(2027, 2, 7, 9, 0),
    );
    expect(
      prochaineDateSelonFrequence(depart, FrequenceDInventaire.mois),
      DateTime.utc(2027, 2, 28, 9, 0),
    );
    expect(
      prochaineDateSelonFrequence(DateTime.utc(2028, 2, 29, 9, 0), FrequenceDInventaire.annee),
      DateTime.utc(2029, 2, 28, 9, 0),
    );
  });

  test("seul le gerant programme et valide la correction du stock", () async {
    final base = creerBaseEnMemoire();
    addTearDown(base.close);
    await preparerCatalogue(base);
    await ajouterLot(base, id: "lot-1");
    await ajouterLot(base, id: "lot-2");

    await base.into(base.utilisateurs).insert(
          UtilisateursCompanion.insert(
            id: "u-gerant",
            boutiqueId: BOUTIQUE_TEST,
            nom: "Awa",
            role: Role.gerant,
            creeLe: DateTime.utc(2027, 1, 1),
          ),
        );
    await base.into(base.utilisateurs).insert(
          UtilisateursCompanion.insert(
            id: "u-vendeur",
            boutiqueId: BOUTIQUE_TEST,
            nom: "Moussa",
            role: Role.vendeur,
            creeLe: DateTime.utc(2027, 1, 1),
          ),
        );

    final horloge = HorlogeFixe(DateTime.utc(2027, 1, 2, 10, 30));
    final generateur = GenerateurSequentiel();
    final stock = DepotDeStockLocal(base, horloge);
    final enregistrer = EnregistrerInventaire(
      depotDeStock: stock,
      horloge: horloge,
      generateur: generateur,
    );
    final depot = DepotDInventairesLocal(base, horloge, generateur);

    await stock.enregistrerOperation(
      operationId: "op-init",
      mouvements: [
        creerMouvement(
          id: "m-1",
          operationId: "op-init",
          type: TypeDeMouvement.reception,
          variation: 10,
          lotId: "lot-1",
        ),
        creerMouvement(
          id: "m-2",
          operationId: "op-init",
          type: TypeDeMouvement.reception,
          variation: 5,
          lotId: "lot-2",
        ),
      ],
    );

    final refusProg = await depot.programmer(
      boutiqueId: BOUTIQUE_TEST,
      role: Role.vendeur,
      titre: "Test",
      frequence: FrequenceDInventaire.jour,
      prochaineEcheance: DateTime.utc(2027, 1, 3),
    );
    expect(refusProg.erreurOuNull, isNotNull);

    final progOk = await depot.programmer(
      boutiqueId: BOUTIQUE_TEST,
      role: Role.gerant,
      titre: "Contrôle hebdomadaire",
      frequence: FrequenceDInventaire.semaine,
      prochaineEcheance: DateTime.utc(2027, 1, 9),
      assigneA: "u-vendeur",
      creePar: "u-gerant",
    );
    expect(progOk.valeurOuNull, isNotNull);

    final sessionId = await depot.soumettreComptage(
      boutiqueId: BOUTIQUE_TEST,
      utilisateurId: "u-vendeur",
      planningId: progOk.valeurOuNull,
      lignes: const [
        SaisieDeVerification(
          declinaisonId: DECLINAISON_TEST,
          lotId: "lot-1",
          attendu: 10,
          trouve: 8,
          conforme: false,
        ),
        SaisieDeVerification(
          declinaisonId: DECLINAISON_TEST,
          lotId: "lot-2",
          attendu: 5,
          trouve: 7,
          conforme: false,
        ),
      ],
    );

    // tant que le gerant n'a pas valide, le stock reste inchange
    var lots = await stock.lotsDisponibles(DECLINAISON_TEST);
    expect(lots.singleWhere((l) => l.lot.id == "lot-1").stock.unites, 10);
    expect(lots.singleWhere((l) => l.lot.id == "lot-2").stock.unites, 5);

    // refus si un non-gerant tente de valider
    final refusValid = await depot.validerEtCorriger(
      sessionId: sessionId,
      boutiqueId: BOUTIQUE_TEST,
      emplacementId: EMPLACEMENT_TEST,
      gerantId: "u-vendeur",
      role: Role.vendeur,
      enregistrerInventaire: enregistrer,
    );
    expect(refusValid.erreurOuNull, isNotNull);

    // validation par le gerant : reutilise EnregistrerInventaire
    final validOk = await depot.validerEtCorriger(
      sessionId: sessionId,
      boutiqueId: BOUTIQUE_TEST,
      emplacementId: EMPLACEMENT_TEST,
      gerantId: "u-gerant",
      role: Role.gerant,
      enregistrerInventaire: enregistrer,
    );
    expect(validOk.erreurOuNull, isNull);

    lots = await stock.lotsDisponibles(DECLINAISON_TEST);
    expect(lots.singleWhere((l) => l.lot.id == "lot-1").stock.unites, 8);
    expect(lots.singleWhere((l) => l.lot.id == "lot-2").stock.unites, 7);

    final resumes = await depot.listerSessions(BOUTIQUE_TEST);
    expect(resumes.single.personne, "Moussa");
    expect(resumes.single.produitsVerifies, 1);
    expect(resumes.single.manquants, 1);
    expect(resumes.single.enTrop, 1);
    expect(resumes.single.statut, StatutDInventaire.valide);
  });
}
