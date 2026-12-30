import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/depots/depot_de_catalogue.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/article_de_caisse.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/cas_d_usage/enregistrer_vente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/demande_de_vente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/remise.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente.dart";
import "package:go_mystock/fonctionnalites/ventes/presentation/controleur_de_caisse.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/securite/session_de_travail.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/resultat.dart";

import "../../../aides/depots_en_memoire.dart";

const lait = ArticleDeCaisse(
  declinaisonId: "lait",
  libelle: "Lait 400 g",
  prixDeVente: Montant(3500),
  unite: UniteDeBase.piece,
  codeBarres: "123",
);

class CatalogueDeTest implements DepotDeCatalogue {
  @override
  Future<List<ArticleDeCaisse>> rechercher({
    required String boutiqueId,
    required String texte,
    int limite = 30,
  }) async {
    if (lait.libelle.toLowerCase().contains(texte.toLowerCase())) {
      return [lait];
    }
    return const [];
  }

  @override
  Future<ArticleDeCaisse?> parCodeBarres({
    required String boutiqueId,
    required String codeBarres,
  }) async {
    if (codeBarres == "123") {
      return lait;
    }
    return null;
  }
}

void main() {
  late DepotDeStockEnMemoire stock;
  late DepotDeVentesEnMemoire ventes;
  late ProviderContainer conteneur;

  const session = SessionDeTravail(
    utilisateurId: "utilisateur-1",
    nomAffiche: "Awa",
    role: Role.vendeur,
    boutiqueId: "boutique-1",
    emplacementId: "emplacement-1",
  );

  setUp(() {
    stock = DepotDeStockEnMemoire();
    ventes = DepotDeVentesEnMemoire();
    conteneur = ProviderContainer(
      overrides: [
        fournisseurDepotDeCatalogue.overrideWithValue(CatalogueDeTest()),
        fournisseurGenerateurDIdentifiants.overrideWithValue(GenerateurSequentiel()),
        fournisseurEnregistrerVente.overrideWith((ref) {
          return EnregistrerVente(
            depotDeStock: stock,
            depotDeVentes: ventes,
            horloge: HorlogeFixe(DateTime.utc(2026, 10, 18, 9)),
            generateur: GenerateurSequentiel(),
          );
        }),
      ],
    );
    addTearDown(conteneur.dispose);
    conteneur.read(fournisseurSession.notifier).ouvrir(session);
  });

  ControleurDeCaisse controleur() => conteneur.read(fournisseurControleurDeCaisse.notifier);

  test("la recherche remplit les resultats, un texte vide les efface", () async {
    await controleur().rechercher("lait");
    expect(conteneur.read(fournisseurControleurDeCaisse).resultats, [lait]);
    await controleur().rechercher("  ");
    expect(conteneur.read(fournisseurControleurDeCaisse).resultats, isEmpty);
  });

  test("un code-barres inconnu previent sans rien ajouter", () async {
    await controleur().scannerCodeBarres("999");
    final etat = conteneur.read(fournisseurControleurDeCaisse);
    expect(etat.panier.estVide, isTrue);
    expect(etat.messageDErreur, contains("999"));
  });

  test("un code-barres connu ajoute l'article au panier", () async {
    await controleur().scannerCodeBarres("123");
    expect(conteneur.read(fournisseurControleurDeCaisse).panier.lignes, hasLength(1));
  });

  test("encaisser enregistre la vente et remet la caisse a zero", () async {
    stock.ajouterLot(declinaisonId: "lait", lotId: "L1", stock: 10);
    controleur().ajouterArticle(lait);
    controleur().ajouterArticle(lait);
    controleur().changerPrix("lait", const Montant(3500));
    await controleur().encaisser();

    final etat = conteneur.read(fournisseurControleurDeCaisse);
    expect(etat.panier.estVide, isTrue);
    expect(etat.estEnEnregistrement, isFalse);
    expect(etat.derniereVente?.vente.total, const Montant(7000));
    expect(ventes.ventes, hasLength(1));
    expect(ventes.mouvements, isNotEmpty);
  });

  test("une remise au-dessus du plafond demande l'approbation sans rien vendre", () async {
    stock.ajouterLot(declinaisonId: "lait", lotId: "L1", stock: 10);
    controleur().ajouterArticle(lait);
    controleur().appliquerRemise(const RemiseEnPourcentage(20));
    controleur().changerPrix("lait", const Montant(3500));
    final doitApprouver = await controleur().encaisser();

    final etat = conteneur.read(fournisseurControleurDeCaisse);
    expect(doitApprouver, isTrue);
    expect(etat.panier.estVide, isFalse);
    expect(etat.estEnEnregistrement, isFalse);
    expect(etat.messageDErreur, isNull);
    expect(ventes.ventes, isEmpty);
  });

  test("une remise sous le plafond s'encaisse sans approbation", () async {
    stock.ajouterLot(declinaisonId: "lait", lotId: "L1", stock: 10);
    controleur().ajouterArticle(lait);
    controleur().appliquerRemise(const RemiseEnPourcentage(10));
    controleur().changerPrix("lait", const Montant(3500));
    final doitApprouver = await controleur().encaisser();

    expect(doitApprouver, isFalse);
    final vente = conteneur.read(fournisseurControleurDeCaisse).derniereVente;
    expect(vente?.vente.total, const Montant(3150));
  });

  test("un panier vide ne declenche aucune vente", () async {
    await controleur().encaisser();
    expect(conteneur.read(fournisseurControleurDeCaisse).derniereVente, isNull);
    expect(ventes.ventes, isEmpty);
  });

  test("sans session, rien n'est recherche ni vendu", () async {
    conteneur.read(fournisseurSession.notifier).fermer();
    await controleur().rechercher("lait");
    expect(conteneur.read(fournisseurControleurDeCaisse).resultats, isEmpty);
  });

  test("une exception lors de la vente debloque le bouton et garde le panier", () async {
    final conteneurEnPanne = ProviderContainer(
      overrides: [
        fournisseurDepotDeCatalogue.overrideWithValue(CatalogueDeTest()),
        fournisseurGenerateurDIdentifiants.overrideWithValue(GenerateurSequentiel()),
        fournisseurEnregistrerVente.overrideWithValue(
          _EnregistrerVenteQuiEchoue(
            depotDeStock: stock,
            depotDeVentes: ventes,
            horloge: HorlogeFixe(DateTime.utc(2026, 12, 30, 6)),
            generateur: GenerateurSequentiel(),
          ),
        ),
      ],
    );
    addTearDown(conteneurEnPanne.dispose);
    conteneurEnPanne.read(fournisseurSession.notifier).ouvrir(session);
    final c = conteneurEnPanne.read(fournisseurControleurDeCaisse.notifier);
    c.ajouterArticle(lait);
    c.changerPrix("lait", const Montant(3500));

    final doitApprouver = await c.encaisser();

    final etat = conteneurEnPanne.read(fournisseurControleurDeCaisse);
    expect(doitApprouver, isFalse);
    expect(etat.estEnEnregistrement, isFalse);
    expect(etat.panier.lignes, hasLength(1));
    expect(etat.messageDErreur, "La vente n'a pas pu être enregistrée. Réessayez.");
  });
}

class _EnregistrerVenteQuiEchoue extends EnregistrerVente {
  _EnregistrerVenteQuiEchoue({
    required super.depotDeStock,
    required super.depotDeVentes,
    required super.horloge,
    required super.generateur,
  });

  @override
  Future<Resultat<ResumeDeVente>> executer(DemandeDeVente demande) async {
    throw StateError("panne inattendue");
  }
}
