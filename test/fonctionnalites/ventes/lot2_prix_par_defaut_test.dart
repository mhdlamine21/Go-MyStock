import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/article_de_caisse.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/configuration/donnees/depot_de_parametres_local.dart";
import "package:go_mystock/fonctionnalites/configuration/presentation/prix_automatique.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/cas_d_usage/enregistrer_vente.dart";
import "package:go_mystock/fonctionnalites/ventes/presentation/controleur_de_caisse.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/securite/session_de_travail.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

import "../../aide_base_en_memoire.dart";
import "../../aides/depots_en_memoire.dart";

const _savon = ArticleDeCaisse(
  declinaisonId: "savon",
  libelle: "Savon",
  prixDeVente: Montant(1000),
  prixMinimum: Montant(800),
  unite: UniteDeBase.piece,
);

const _sessionVendeur = SessionDeTravail(
  utilisateurId: "u-1",
  nomAffiche: "Awa",
  role: Role.vendeur,
  boutiqueId: BOUTIQUE_TEST,
  emplacementId: "e-1",
);

class _PrixAutoDesactive extends ReglagePrixAutomatique {
  @override
  bool build() {
    return false;
  }
}

void main() {
  test("le reglage remplirPrixAutomatiquement est active par defaut", () async {
    final base = creerBaseEnMemoire();
    addTearDown(base.close);
    await preparerCatalogue(base);
    final depot = DepotDeParametresLocal(base, GenerateurSequentiel());

    final parametres = await depot.lire(BOUTIQUE_TEST);
    expect(parametres?.remplirPrixAutomatiquement, isTrue);

    await depot.enregistrer(
      boutiqueId: BOUTIQUE_TEST,
      nomDeBoutique: "Boutique Test",
      delaiDInactiviteEnMinutes: 5,
      remplirPrixAutomatiquement: false,
      modifieLe: DateTime.utc(2027, 1, 1),
    );
    final relus = await depot.lire(BOUTIQUE_TEST);
    expect(relus?.remplirPrixAutomatiquement, isFalse);
  });

  test("mode active : prix rempli, recalcule avec la quantite, minimum respecte", () async {
    final stock = DepotDeStockEnMemoire()
      ..ajouterLot(declinaisonId: "savon", lotId: "L1", stock: 10);
    final ventes = DepotDeVentesEnMemoire();
    final conteneur = ProviderContainer(
      overrides: [
        fournisseurGenerateurDIdentifiants.overrideWithValue(GenerateurSequentiel()),
        fournisseurEnregistrerVente.overrideWithValue(
          EnregistrerVente(
            depotDeStock: stock,
            depotDeVentes: ventes,
            horloge: HorlogeFixe(DateTime.utc(2027, 1, 1)),
            generateur: GenerateurSequentiel(),
          ),
        ),
      ],
    );
    addTearDown(conteneur.dispose);
    conteneur.read(fournisseurSession.notifier).ouvrir(_sessionVendeur);
    final c = conteneur.read(fournisseurControleurDeCaisse.notifier);

    c.ajouterArticle(_savon);
    var ligne = conteneur.read(fournisseurControleurDeCaisse).panier.lignes.single;
    expect(ligne.prixASaisir, isFalse);
    expect(ligne.total, const Montant(1000));

    c.changerQuantite("savon", const Quantite(3));
    ligne = conteneur.read(fournisseurControleurDeCaisse).panier.lignes.single;
    expect(ligne.total, const Montant(3000));

    // montant modifie manuellement : garde quand la quantite change
    c.changerTotal("savon", const Quantite(3), const Montant(2700));
    c.changerQuantite("savon", const Quantite(4));
    ligne = conteneur.read(fournisseurControleurDeCaisse).panier.lignes.single;
    expect(ligne.total, const Montant(2700));

    // sous le prix minimum : demande toujours l'accord du gerant
    c.changerPrix("savon", const Montant(700));
    final doitApprouver = await c.encaisser();
    expect(doitApprouver, isTrue);
    expect(ventes.ventes, isEmpty);
  });

  test("mode desactive : prix vide a l'ajout", () async {
    final conteneur = ProviderContainer(
      overrides: [
        fournisseurPrixAutomatique.overrideWith(_PrixAutoDesactive.new),
      ],
    );
    addTearDown(conteneur.dispose);
    conteneur.read(fournisseurSession.notifier).ouvrir(_sessionVendeur);
    final c = conteneur.read(fournisseurControleurDeCaisse.notifier);

    c.ajouterArticle(_savon);
    final ligne = conteneur.read(fournisseurControleurDeCaisse).panier.lignes.single;
    expect(ligne.prixASaisir, isTrue);
    expect(ligne.prixUnitaire, Montant.zero);
  });
}
