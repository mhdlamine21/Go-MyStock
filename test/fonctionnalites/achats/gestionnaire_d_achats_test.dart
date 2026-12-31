import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/achats/domaine/entites/achat.dart";
import "package:go_mystock/fonctionnalites/achats/domaine/services/gestionnaire_d_achats.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/montant.dart";

import "../../aides/depots_en_memoire.dart";

void main() {
  late GestionnaireDAchats gestionnaire;
  late Fournisseur fournisseur;

  setUp(() {
    gestionnaire = GestionnaireDAchats(
      generateur: GenerateurSequentiel(),
      horloge: HorlogeFixe(DateTime.utc(2026, 12, 31, 12)),
    );
    fournisseur = const Fournisseur(
      id: "f-1",
      boutiqueId: "boutique-1",
      nom: "Grossiste Sandaga",
      telephone: "775556677",
    );
  });

  test("calcule le cout unitaire reel avec perte (freinte)", () {
    // 10000 FCFA pour 12 pieces, mais 2 cassees (freinte) => 10 pieces utilisables => 1000 FCFA/piece
    final resultat = gestionnaire.enregistrerAchat(
      boutiqueId: "boutique-1",
      fournisseur: fournisseur,
      modeDeReglement: ModeDeReglementAchat.paye,
      lignes: const [
        LigneDAchat(
          declinaisonId: "d-lait",
          numeroDeLot: "L-1",
          coutTotal: Montant(10000),
          quantiteRecue: 12,
          perteFreinte: 2,
        ),
      ],
    );

    expect(resultat.estSucces, isTrue);
    final lot = resultat.valeurOuNull!.lotsCrees.single;
    expect(lot.quantiteStockable, 10);
    expect(lot.coutUnitaire.francs, 1000);
    expect(resultat.valeurOuNull!.detteFournisseur.francs, 0);
  });

  test("gere deux lots a prix differents et conserve l'historique", () {
    final premier = gestionnaire.enregistrerAchat(
      boutiqueId: "boutique-1",
      fournisseur: fournisseur,
      modeDeReglement: ModeDeReglementAchat.paye,
      lignes: const [
        LigneDAchat(
          declinaisonId: "d-riz",
          numeroDeLot: "L-A",
          coutTotal: Montant(18000),
          quantiteRecue: 50000, // 50 kg en grammes
          diviseurDePrix: 1000,
        ),
      ],
    );
    final second = gestionnaire.enregistrerAchat(
      boutiqueId: "boutique-1",
      fournisseur: fournisseur,
      modeDeReglement: ModeDeReglementAchat.paye,
      lignes: const [
        LigneDAchat(
          declinaisonId: "d-riz",
          numeroDeLot: "L-B",
          coutTotal: Montant(20000),
          quantiteRecue: 50000,
          diviseurDePrix: 1000,
        ),
      ],
    );

    expect(premier.valeurOuNull!.lotsCrees.single.coutUnitaire.francs, 360);
    expect(second.valeurOuNull!.lotsCrees.single.coutUnitaire.francs, 400);

    final historique = gestionnaire.historiquePour("d-riz");
    expect(historique.length, 2);
    expect(historique.first.coutUnitaire.francs, 360);
    expect(historique.last.coutUnitaire.francs, 400);
  });

  test("calcule la dette fournisseur pour un achat a credit", () {
    final resultat = gestionnaire.enregistrerAchat(
      boutiqueId: "boutique-1",
      fournisseur: fournisseur,
      modeDeReglement: ModeDeReglementAchat.credit,
      montantPaye: const Montant(15000),
      lignes: const [
        LigneDAchat(
          declinaisonId: "d-huile",
          numeroDeLot: "L-10",
          coutTotal: Montant(40000),
          quantiteRecue: 20,
        ),
      ],
    );

    expect(resultat.estSucces, isTrue);
    final achat = resultat.valeurOuNull!;
    expect(achat.totalAchat.francs, 40000);
    expect(achat.detteFournisseur.francs, 25000);
  });

  test("refuse une perte superieure ou egale a la quantite recue", () {
    final resultat = gestionnaire.enregistrerAchat(
      boutiqueId: "boutique-1",
      fournisseur: fournisseur,
      modeDeReglement: ModeDeReglementAchat.paye,
      lignes: const [
        LigneDAchat(
          declinaisonId: "d-lait",
          numeroDeLot: "L-ERR",
          coutTotal: Montant(5000),
          quantiteRecue: 5,
          perteFreinte: 5,
        ),
      ],
    );

    expect(resultat.erreurOuNull, isA<AchatInvalide>());
  });
}
