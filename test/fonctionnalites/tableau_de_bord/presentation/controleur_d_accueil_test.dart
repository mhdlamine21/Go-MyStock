import "package:drift/drift.dart" hide isNull;
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/passerelle_serveur.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/fonctionnalites/tableau_de_bord/domaine/entites/tableau_de_bord.dart";
import "package:go_mystock/fonctionnalites/tableau_de_bord/presentation/controleur_d_accueil.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/securite/session_de_travail.dart";
import "package:go_mystock/noyau/temps/horloge.dart";

import "../../../aide_base_en_memoire.dart";

class ReseauDeTest implements EtatDuReseau {
  ReseauDeTest(this.enLigne);

  final bool enLigne;

  @override
  Future<bool> estEnLigne() async => enLigne;
}

void main() {
  late BaseLocale base;

  ProviderContainer creerConteneur({required bool enLigne, required Role role}) {
    final conteneur = ProviderContainer(
      overrides: [
        fournisseurBaseLocale.overrideWithValue(base),
        fournisseurHorloge.overrideWithValue(HorlogeFixe(DateTime.utc(2026, 10, 19, 9))),
        fournisseurEtatDuReseau.overrideWithValue(ReseauDeTest(enLigne)),
      ],
    );
    addTearDown(conteneur.dispose);
    conteneur.read(fournisseurSession.notifier).ouvrir(
      SessionDeTravail(
        utilisateurId: "utilisateur-1",
        nomAffiche: "Awa",
        role: role,
        boutiqueId: BOUTIQUE_TEST,
        emplacementId: EMPLACEMENT_TEST,
      ),
    );
    return conteneur;
  }

  setUp(() async {
    base = creerBaseEnMemoire();
    await preparerCatalogue(base);
  });

  tearDown(() async {
    await base.close();
  });

  test("charge le tableau et l'etat de synchro, a jour quand la file est vide", () async {
    final conteneur = creerConteneur(enLigne: true, role: Role.gerant);
    await conteneur.read(fournisseurControleurDAccueil.notifier).charger();
    final etat = conteneur.read(fournisseurControleurDAccueil);
    expect(etat.estEnChargement, isFalse);
    expect(etat.messageDErreur, isNull);
    expect(etat.tableau?.indicateurs.nombreDeVentes, 0);
    expect(etat.etatDeSynchro?.estAJour, isTrue);
    expect(etat.estEnLigne, isTrue);
  });

  Future<void> ajouterMouvement(String id, int variation, TypeDeMouvement type) async {
    await base.into(base.mouvementsDeStock).insert(
          MouvementsDeStockCompanion.insert(
            id: id,
            boutiqueId: BOUTIQUE_TEST,
            emplacementId: EMPLACEMENT_TEST,
            declinaisonId: DECLINAISON_TEST,
            typeDeMouvement: type,
            variation: variation,
            lotId: const Value("lot-accueil"),
            horodatage: DateTime.utc(2026, 10, 1),
            utilisateurId: "utilisateur-1",
            operationId: "operation-$id",
          ),
        );
  }

  test("un produit jamais recu n'est pas une rupture", () async {
    final conteneur = creerConteneur(enLigne: true, role: Role.gerant);
    await conteneur.read(fournisseurControleurDAccueil.notifier).charger();
    final taches = conteneur.read(fournisseurControleurDAccueil).tableau!.taches;
    expect(taches.where((tache) => tache.type == TypeDeTache.ruptures), isEmpty);
  });

  test("un produit recu puis epuise est une rupture", () async {
    await ajouterLot(base, id: "lot-accueil");
    await ajouterMouvement("m1", 5, TypeDeMouvement.reception);
    await ajouterMouvement("m2", -5, TypeDeMouvement.vente);
    final conteneur = creerConteneur(enLigne: true, role: Role.gerant);
    await conteneur.read(fournisseurControleurDAccueil.notifier).charger();
    final taches = conteneur.read(fournisseurControleurDAccueil).tableau!.taches;
    expect(taches.map((tache) => tache.type), contains(TypeDeTache.ruptures));
  });

  test("hors ligne est reporte tel quel", () async {
    final conteneur = creerConteneur(enLigne: false, role: Role.vendeur);
    await conteneur.read(fournisseurControleurDAccueil.notifier).charger();
    expect(conteneur.read(fournisseurControleurDAccueil).estEnLigne, isFalse);
  });

  test("le vendeur ne voit jamais de perte chiffree", () async {
    final conteneur = creerConteneur(enLigne: true, role: Role.vendeur);
    await conteneur.read(fournisseurControleurDAccueil.notifier).charger();
    expect(conteneur.read(fournisseurControleurDAccueil).tableau?.perteExposee, isNull);
  });

  test("sans session, rien n'est charge", () async {
    final conteneur = creerConteneur(enLigne: true, role: Role.gerant);
    conteneur.read(fournisseurSession.notifier).fermer();
    await conteneur.read(fournisseurControleurDAccueil.notifier).charger();
    expect(conteneur.read(fournisseurControleurDAccueil).estEnChargement, isTrue);
  });
}
