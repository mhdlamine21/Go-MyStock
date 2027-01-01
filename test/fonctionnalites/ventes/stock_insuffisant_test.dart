import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/ventes/domaine/cas_d_usage/enregistrer_vente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/demande_de_vente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/erreurs_de_vente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/ligne_de_panier.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/mode_de_paiement.dart";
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
      horloge: HorlogeFixe(DateTime.utc(2026, 12, 31)),
      generateur: GenerateurSequentiel(),
    );
    stock.ajouterLot(declinaisonId: "lait", lotId: "L1", stock: 20);
  });

  DemandeDeVente demande(int quantite, {Role role = Role.vendeur, String? approbateurId}) {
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
          quantite: Quantite(quantite),
          prixUnitaire: const Montant(500),
        ),
      ],
      modeDePaiement: ModeDePaiement.especes,
      approbateurId: approbateurId,
    );
  }

  test("le vendeur peut vendre tout le stock", () async {
    await enregistrer.executer(demande(20));
    expect(ventes.ventes, hasLength(1));
  });

  test("le vendeur ne peut pas vendre 21 quand il reste 20", () async {
    final resultat = await enregistrer.executer(demande(21));
    expect(resultat.erreurOuNull, isA<VenteAuDelaDuStock>());
    expect(ventes.ventes, isEmpty);
  });

  test("avec l'accord du gerant la vente passe", () async {
    await enregistrer.executer(demande(21, approbateurId: "gerant-1"));
    expect(ventes.ventes, hasLength(1));
  });

  test("le gerant n'a pas besoin de code", () async {
    await enregistrer.executer(demande(21, role: Role.gerant));
    expect(ventes.ventes, hasLength(1));
  });

  test("le montant convenu est enregistre tel quel", () async {
    final base = demande(3);
    await enregistrer.executer(
      DemandeDeVente(
        venteId: base.venteId,
        boutiqueId: base.boutiqueId,
        emplacementId: base.emplacementId,
        utilisateurId: base.utilisateurId,
        role: base.role,
        lignes: [base.lignes.single.copier(totalConvenu: const Montant(1000))],
        modeDePaiement: base.modeDePaiement,
      ),
    );
    expect(ventes.ventes.single.total.francs, 1000);
    expect(ventes.ventes.single.lignes.single.totalLigne.francs, 1000);
  });
}
