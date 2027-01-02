import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/depots/depot_de_catalogue.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/article_de_caisse.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/configuration/presentation/prix_automatique.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/cas_d_usage/enregistrer_vente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/ligne_de_panier.dart";
import "package:go_mystock/fonctionnalites/ventes/presentation/bouton_de_prix.dart";
import "package:go_mystock/fonctionnalites/ventes/presentation/controleur_de_caisse.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/securite/session_de_travail.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/theme/theme_go_mystock.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

import "../../../aides/depots_en_memoire.dart";

const rizAuKilo = ArticleDeCaisse(
  declinaisonId: "riz",
  libelle: "Riz brisé",
  prixDeVente: Montant(750),
  unite: UniteDeBase.gramme,
  codeBarres: "456",
);

class _CatalogueRiz implements DepotDeCatalogue {
  @override
  Future<List<ArticleDeCaisse>> rechercher({
    required String boutiqueId,
    required String texte,
    int limite = 30,
  }) async {
    return const [rizAuKilo];
  }

  @override
  Future<ArticleDeCaisse?> parCodeBarres({
    required String boutiqueId,
    required String codeBarres,
  }) async {
    if (codeBarres == "456") {
      return rizAuKilo;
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
        fournisseurPrixAutomatique.overrideWith(_PrixAutoDesactive.new),
        fournisseurDepotDeCatalogue.overrideWithValue(_CatalogueRiz()),
        fournisseurGenerateurDIdentifiants.overrideWithValue(GenerateurSequentiel()),
        fournisseurEnregistrerVente.overrideWith((ref) {
          return EnregistrerVente(
            depotDeStock: stock,
            depotDeVentes: ventes,
            horloge: HorlogeFixe(DateTime.utc(2026, 12, 27, 9)),
            generateur: GenerateurSequentiel(),
          );
        }),
      ],
    );
    addTearDown(conteneur.dispose);
    conteneur.read(fournisseurSession.notifier).ouvrir(session);
  });

  ControleurDeCaisse controleur() => conteneur.read(fournisseurControleurDeCaisse.notifier);

  test("encaisser refuse une ligne sans prix", () async {
    stock.ajouterLot(declinaisonId: "riz", lotId: "L1", stock: 5000);
    controleur().ajouterArticle(rizAuKilo);
    await controleur().encaisser();

    final etat = conteneur.read(fournisseurControleurDeCaisse);
    expect(etat.messageDErreur, contains("saisissez le prix"));
    expect(ventes.ventes, isEmpty);
  });

  test("500 g a 800 F le kilo donnent 400 F", () async {
    stock.ajouterLot(declinaisonId: "riz", lotId: "L1", stock: 5000);
    controleur().ajouterArticle(rizAuKilo);
    controleur().changerQuantite("riz", const Quantite(500));
    controleur().changerPrix("riz", const Montant(800));
    await controleur().encaisser();

    final vente = conteneur.read(fournisseurControleurDeCaisse).derniereVente;
    expect(vente?.vente.total, const Montant(400));
  });

  test("le scan ajoute l'article avec le prix a saisir", () async {
    await controleur().scannerCodeBarres("456");
    final ligne = conteneur.read(fournisseurControleurDeCaisse).panier.lignes.single;
    expect(ligne.prixASaisir, isTrue);
    expect(ligne.prixUnitaire, Montant.zero);
    expect(ligne.prixSouhaite, const Montant(750));
  });

  testWidgets("un produit au poids affiche / kg sur le bouton et le prix souhaite", (
    testeur,
  ) async {
    Montant? saisi;
    final ligne = const LigneDePanier(
      declinaisonId: "riz",
      libelle: "Riz brisé",
      quantite: Quantite(500),
      prixUnitaire: Montant.zero,
      diviseurDePrix: 1000,
      prixSouhaite: Montant(750),
    );
    await testeur.pumpWidget(
      MaterialApp(
        theme: ThemeGoMyStock.clair,
        home: Scaffold(
          body: BoutonDePrix(ligne: ligne, surPrix: (prix) => saisi = prix),
        ),
      ),
    );

    expect(find.text("Saisir le prix / kg"), findsOneWidget);
    expect(find.textContaining("/ kg"), findsNWidgets(2));

    await testeur.tap(find.text("Saisir le prix / kg"));
    await testeur.pumpAndSettle();
    await testeur.tap(find.text("Taper le prix pour 1 kg"));
    await testeur.pump();
    await testeur.enterText(find.byKey(const Key("champ_prix")), "800");
    await testeur.tap(find.text("Valider"));
    await testeur.pumpAndSettle();

    expect(saisi, const Montant(800));
  });

  testWidgets("un produit a la piece n'affiche pas / kg", (testeur) async {
    final ligne = const LigneDePanier(
      declinaisonId: "savon",
      libelle: "Savon",
      quantite: Quantite(1),
      prixUnitaire: Montant(500),
      diviseurDePrix: 1,
      prixSouhaite: Montant(600),
    );
    await testeur.pumpWidget(
      MaterialApp(
        theme: ThemeGoMyStock.clair,
        home: Scaffold(
          body: BoutonDePrix(ligne: ligne, surPrix: (_) {}),
        ),
      ),
    );

    expect(find.text("Saisir le prix / kg"), findsNothing);
    expect(find.textContaining("/ kg"), findsNothing);
    expect(find.textContaining("Prix : "), findsOneWidget);
  });
}

class _PrixAutoDesactive extends ReglagePrixAutomatique {
  @override
  bool build() {
    return false;
  }
}
