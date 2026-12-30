import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/ventes/domaine/cas_d_usage/enregistrer_vente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/demande_de_vente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/erreurs_de_vente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/ligne_de_panier.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/mode_de_paiement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/remise.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

import "../../aides/depots_en_memoire.dart";

void main() {
  late DepotDeStockEnMemoire stock;
  late DepotDeVentesEnMemoire ventes;
  late EnregistrerVente enregistrer;

  setUp(() {
    stock = DepotDeStockEnMemoire();
    ventes = DepotDeVentesEnMemoire();
    enregistrer = EnregistrerVente(
      depotDeStock: stock,
      depotDeVentes: ventes,
      horloge: HorlogeFixe(DateTime.utc(2026, 12, 27)),
      generateur: GenerateurSequentiel(),
    );
    stock.ajouterLot(declinaisonId: "lait", lotId: "L1", stock: 10);
  });

  DemandeDeVente demande(int prix, {Role role = Role.vendeur, String? approbateurId, Remise? remise}) {
    return DemandeDeVente(
      venteId: "vente-1",
      boutiqueId: "boutique-1",
      emplacementId: "emplacement-1",
      utilisateurId: "utilisateur-1",
      role: role,
      lignes: [
        LigneDePanier(
          declinaisonId: "lait",
          libelle: "Lait",
          quantite: const Quantite(1),
          prixUnitaire: Montant(prix),
          prixSouhaite: const Montant(1000),
          prixMinimum: const Montant(800),
        ),
      ],
      modeDePaiement: ModeDePaiement.especes,
      approbateurId: approbateurId,
      remise: remise,
    );
  }

  test("un vendeur sous le minimum est bloque", () async {
    final resultat = await enregistrer.executer(demande(700));
    expect(resultat.erreurOuNull, isA<PrixSousLeMinimum>());
    expect(ventes.ventes, isEmpty);
  });

  test("avec l'accord du gerant la vente passe", () async {
    await enregistrer.executer(demande(700, approbateurId: "gerant-1"));
    expect(ventes.ventes, hasLength(1));
  });

  test("au minimum, aucun code n'est demande", () async {
    await enregistrer.executer(demande(800));
    expect(ventes.ventes, hasLength(1));
  });

  test("une remise ne permet pas de passer sous le minimum", () async {
    final resultat = await enregistrer.executer(
      demande(800, remise: const RemiseEnPourcentage(5)),
    );
    expect(resultat.erreurOuNull, isA<PrixSousLeMinimum>());
  });

  test("la ligne vendue garde le prix souhaite", () async {
    await enregistrer.executer(demande(900));
    expect(ventes.ventes.single.lignes.single.prixSouhaite!.francs, 1000);
  });
}
