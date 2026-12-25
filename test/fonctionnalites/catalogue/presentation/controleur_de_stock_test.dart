import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/demande_de_produit.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/controleur_de_stock.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/securite/session_de_travail.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

import "../../../aide_base_en_memoire.dart";

void main() {
  late BaseLocale base;
  late ProviderContainer conteneur;

  SessionDeTravail session(Role role) {
    return SessionDeTravail(
      utilisateurId: "utilisateur-1",
      nomAffiche: "Awa",
      role: role,
      boutiqueId: BOUTIQUE_TEST,
      emplacementId: EMPLACEMENT_TEST,
    );
  }

  setUp(() async {
    base = creerBaseEnMemoire();
    await preparerCatalogue(base);
    conteneur = ProviderContainer(
      overrides: [
        fournisseurBaseLocale.overrideWithValue(base),
        fournisseurHorloge.overrideWithValue(HorlogeFixe(DateTime.utc(2026, 10, 19, 9))),
      ],
    );
    addTearDown(() async {
      conteneur.dispose();
      await base.close();
    });
    conteneur.read(fournisseurSession.notifier).ouvrir(session(Role.magasinier));
  });

  ControleurDeStock controleur() => conteneur.read(fournisseurControleurDeStock.notifier);

  DemandeDeProduit demandeDeSavon() {
    return const DemandeDeProduit(
      boutiqueId: BOUTIQUE_TEST,
      role: Role.magasinier,
      nom: "Savon",
      unite: UniteDeBase.piece,
      prixDeVente: Montant(500),
    );
  }

  test("charger liste le catalogue de la boutique", () async {
    await controleur().charger();
    final etat = conteneur.read(fournisseurControleurDeStock);
    expect(etat.estEnChargement, isFalse);
    expect(etat.lignes.map((ligne) => ligne.libelle), ["Lait en poudre 400 g"]);
  });

  test("creer un produit l'ajoute a la liste et annonce le succes", () async {
    await controleur().charger();
    final message = await controleur().creerProduit(demandeDeSavon());
    expect(message, isNull);
    final etat = conteneur.read(fournisseurControleurDeStock);
    expect(etat.lignes.map((ligne) => ligne.libelle), contains("Savon"));
    expect(etat.messageDeSucces, contains("Savon"));
  });

  test("un nom vide rend un message pour le formulaire sans rien creer", () async {
    await controleur().charger();
    final message = await controleur().creerProduit(
      const DemandeDeProduit(
        boutiqueId: BOUTIQUE_TEST,
        role: Role.magasinier,
        nom: " ",
        unite: UniteDeBase.piece,
        prixDeVente: Montant(500),
      ),
    );
    expect(message, contains("nom"));
    expect(conteneur.read(fournisseurControleurDeStock).lignes, hasLength(1));
  });

  test("receptionner augmente le stock affiche", () async {
    await controleur().charger();
    final lait = conteneur.read(fournisseurControleurDeStock).lignes.first;
    final message = await controleur().receptionner(
      produit: lait,
      quantite: const Quantite(24),
      coutUnitaire: const Montant(2800),
      datePeremption: DateCalendaire(2027, 6, 30),
    );
    expect(message, isNull);
    final apres = conteneur.read(fournisseurControleurDeStock).lignes.first;
    expect(apres.stock.unites, 24);
  });

  test("une date de peremption depassee est refusee avec une phrase claire", () async {
    await controleur().charger();
    final lait = conteneur.read(fournisseurControleurDeStock).lignes.first;
    final message = await controleur().receptionner(
      produit: lait,
      quantite: const Quantite(5),
      coutUnitaire: const Montant(2800),
      datePeremption: DateCalendaire(2026, 1, 1),
    );
    expect(message, contains("péremption"));
    expect(conteneur.read(fournisseurControleurDeStock).lignes.first.stock.unites, 0);
  });

  test("le vendeur ne peut ni creer ni receptionner", () async {
    conteneur.read(fournisseurSession.notifier).ouvrir(session(Role.vendeur));
    await controleur().charger();
    final creation = await controleur().creerProduit(
      const DemandeDeProduit(
        boutiqueId: BOUTIQUE_TEST,
        role: Role.vendeur,
        nom: "Savon",
        unite: UniteDeBase.piece,
        prixDeVente: Montant(500),
      ),
    );
    expect(creation, contains("rôle"));
    final lait = conteneur.read(fournisseurControleurDeStock).lignes.first;
    final reception = await controleur().receptionner(
      produit: lait,
      quantite: const Quantite(5),
      coutUnitaire: const Montant(100),
    );
    expect(reception, contains("rôle"));
  });

  Future<void> recevoir(int quantite) async {
    await controleur().charger();
    final lait = conteneur.read(fournisseurControleurDeStock).lignes.first;
    await controleur().receptionner(
      produit: lait,
      quantite: Quantite(quantite),
      coutUnitaire: const Montant(2800),
    );
  }

  test("declarer une perte diminue le stock avec son motif", () async {
    await recevoir(24);
    final lait = conteneur.read(fournisseurControleurDeStock).lignes.first;
    final message = await controleur().declarerPerte(
      produit: lait,
      quantite: const Quantite(4),
      type: TypeDeMouvement.perte,
      motif: "Périmé",
    );
    expect(message, isNull);
    expect(conteneur.read(fournisseurControleurDeStock).lignes.first.stock.unites, 20);
  });

  test("une perte sans motif est refusee", () async {
    await recevoir(10);
    final lait = conteneur.read(fournisseurControleurDeStock).lignes.first;
    final message = await controleur().declarerPerte(
      produit: lait,
      quantite: const Quantite(1),
      type: TypeDeMouvement.casse,
      motif: "  ",
    );
    expect(message, contains("motif"));
    expect(conteneur.read(fournisseurControleurDeStock).lignes.first.stock.unites, 10);
  });

  test("une perte superieure au stock est refusee", () async {
    await recevoir(5);
    final lait = conteneur.read(fournisseurControleurDeStock).lignes.first;
    final message = await controleur().declarerPerte(
      produit: lait,
      quantite: const Quantite(9),
      type: TypeDeMouvement.perte,
      motif: "Vol",
    );
    expect(message, contains("dépasse"));
    expect(conteneur.read(fournisseurControleurDeStock).lignes.first.stock.unites, 5);
  });

  test("l'inventaire corrige l'ecart entre le compte et le stock prevu", () async {
    await recevoir(10);
    final lait = conteneur.read(fournisseurControleurDeStock).lignes.first;
    final lots = await controleur().lotsDuProduit(lait.declinaisonId);
    expect(lots, hasLength(1));
    final message = await controleur().enregistrerInventaire(
      produit: lait,
      comptages: {lots.first.lot.id: const Quantite(7)},
    );
    expect(message, isNull);
    final etat = conteneur.read(fournisseurControleurDeStock);
    expect(etat.lignes.first.stock.unites, 7);
    expect(etat.messageDeSucces, contains("1 écart corrigé"));
  });

  test("un comptage identique au stock ne cree aucun ecart", () async {
    await recevoir(10);
    final lait = conteneur.read(fournisseurControleurDeStock).lignes.first;
    final lots = await controleur().lotsDuProduit(lait.declinaisonId);
    await controleur().enregistrerInventaire(
      produit: lait,
      comptages: {lots.first.lot.id: const Quantite(10)},
    );
    final etat = conteneur.read(fournisseurControleurDeStock);
    expect(etat.lignes.first.stock.unites, 10);
    expect(etat.messageDeSucces, contains("aucun écart"));
  });

  test("un lot inconnu rend un message clair", () async {
    await recevoir(10);
    final lait = conteneur.read(fournisseurControleurDeStock).lignes.first;
    final message = await controleur().enregistrerInventaire(
      produit: lait,
      comptages: {"lot-fantome": const Quantite(3)},
    );
    expect(message, contains("lot"));
  });
}
