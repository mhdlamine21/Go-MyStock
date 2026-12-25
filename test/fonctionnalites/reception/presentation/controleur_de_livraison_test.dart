import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/demande_de_produit.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/controleur_de_stock.dart";
import "package:go_mystock/fonctionnalites/reception/presentation/controleur_de_livraison.dart";
import "package:go_mystock/fonctionnalites/reception/presentation/etat_de_livraison.dart";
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

  ControleurDeLivraison controleur() => conteneur.read(fournisseurControleurDeLivraison.notifier);

  EtatDeLivraison etat() => conteneur.read(fournisseurControleurDeLivraison);

  Future<List<LigneDeLivraison>> deuxLignes() async {
    await conteneur.read(fournisseurControleurDeStock.notifier).creerProduit(
      const DemandeDeProduit(
        boutiqueId: BOUTIQUE_TEST,
        role: Role.magasinier,
        nom: "Savon",
        unite: UniteDeBase.piece,
        prixDeVente: Montant(500),
      ),
    );
    final produits = await controleur().chercherUnProduit("");
    expect(produits, hasLength(2));
    return [
      LigneDeLivraison(
        produit: produits.firstWhere((p) => p.libelle.startsWith("Lait")),
        quantite: const Quantite(24),
        coutUnitaire: const Montant(2800),
        datePeremption: DateCalendaire(2027, 6, 30),
      ),
      LigneDeLivraison(
        produit: produits.firstWhere((p) => p.libelle == "Savon"),
        quantite: const Quantite(10),
        coutUnitaire: const Montant(300),
      ),
    ];
  }

  test("valider enregistre toutes les lignes et vide le bon", () async {
    for (final ligne in await deuxLignes()) {
      controleur().ajouterUneLigne(ligne);
    }
    controleur().definirLeFournisseur("Grossiste Thiès");
    expect(etat().valeurTotale, const Montant(24 * 2800 + 10 * 300));

    final estEnregistree = await controleur().valider();

    expect(estEnregistree, isTrue);
    expect(etat().estVide, isTrue);
    final stock = conteneur.read(fournisseurControleurDeStock).lignes;
    final quantites = {for (final ligne in stock) ligne.libelle: ligne.stock.unites};
    expect(quantites["Savon"], 10);
    expect(quantites.entries.firstWhere((e) => e.key.startsWith("Lait")).value, 24);
  });

  test("un bon vide est refuse avec un message", () async {
    final estEnregistree = await controleur().valider();
    expect(estEnregistree, isFalse);
    expect(etat().messageDErreur, contains("au moins un produit"));
  });

  test("retirer et remplacer une ligne met a jour le total", () async {
    final lignes = await deuxLignes();
    controleur().ajouterUneLigne(lignes[0]);
    controleur().ajouterUneLigne(lignes[1]);
    controleur().retirerUneLigne(0);
    expect(etat().lignes, hasLength(1));
    controleur().remplacerUneLigne(
      0,
      LigneDeLivraison(
        produit: lignes[1].produit,
        quantite: const Quantite(20),
        coutUnitaire: const Montant(300),
      ),
    );
    expect(etat().valeurTotale, const Montant(6000));
    controleur().retirerUneLigne(5);
    expect(etat().lignes, hasLength(1));
  });

  test("une date depassee garde le bon intact et explique", () async {
    final lignes = await deuxLignes();
    controleur().ajouterUneLigne(
      LigneDeLivraison(
        produit: lignes[0].produit,
        quantite: const Quantite(5),
        coutUnitaire: const Montant(2800),
        datePeremption: DateCalendaire(2026, 1, 1),
      ),
    );
    final estEnregistree = await controleur().valider();
    expect(estEnregistree, isFalse);
    expect(etat().messageDErreur, contains("péremption"));
    expect(etat().lignes, hasLength(1));
    expect(etat().estEnEnvoi, isFalse);
  });

  test("le vendeur ne peut pas receptionner", () async {
    final lignes = await deuxLignes();
    controleur().ajouterUneLigne(lignes[1]);
    conteneur.read(fournisseurSession.notifier).ouvrir(session(Role.vendeur));
    final estEnregistree = await controleur().valider();
    expect(estEnregistree, isFalse);
    expect(etat().messageDErreur, contains("rôle"));
  });
}
