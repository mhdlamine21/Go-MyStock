import "package:drift/drift.dart" hide isNull;
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/authentification/presentation/controleur_de_connexion.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/mouvement_de_stock.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/demande_de_vente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/ligne_de_panier.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/mode_de_paiement.dart";
import "package:go_mystock/fonctionnalites/ventes/presentation/controleur_d_historique.dart";
import "package:go_mystock/fonctionnalites/ventes/presentation/formatage_d_historique.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

import "../../../aide_base_en_memoire.dart";

void main() {
  late BaseLocale base;
  late ProviderContainer conteneur;

  final maintenant = DateTime.utc(2026, 10, 21, 10);

  ControleurDHistorique controleur() {
    return conteneur.read(fournisseurControleurDHistorique.notifier);
  }

  // boutique et gerant reels, un produit de 10 pieces et une vente de 3 pieces
  Future<void> preparerUneVente() async {
    final connexion = conteneur.read(fournisseurControleurDeConnexion.notifier);
    await connexion.demarrer();
    await connexion.configurer(nomDeBoutique: "Chez Awa", nomDuGerant: "Awa Diop", pin: "4827");
    final session = conteneur.read(fournisseurSession)!;

    await base.into(base.produits).insert(
          ProduitsCompanion.insert(
            id: "produit-1",
            boutiqueId: session.boutiqueId,
            nom: "Lait",
            uniteDeBase: UniteDeBase.piece,
            creeLe: maintenant,
            modifieLe: maintenant,
          ),
        );
    await base.into(base.declinaisons).insert(
          DeclinaisonsCompanion.insert(
            id: DECLINAISON_TEST,
            produitId: "produit-1",
            libelle: "Standard",
            prixDeVente: 3500,
            creeLe: maintenant,
            modifieLe: maintenant,
            estParDefaut: const Value(true),
          ),
        );
    await ajouterLot(base, id: "A");
    final depotDeStock = conteneur.read(fournisseurDepotDeStock);
    await depotDeStock.enregistrerOperation(
      operationId: "reception-1",
      mouvements: [
        MouvementDeStock.creer(
          id: "r1",
          boutiqueId: session.boutiqueId,
          emplacementId: session.emplacementId,
          declinaisonId: DECLINAISON_TEST,
          lotId: "A",
          type: TypeDeMouvement.reception,
          variation: const Quantite(10),
          horodatage: maintenant,
          utilisateurId: session.utilisateurId,
          operationId: "reception-1",
        ).valeurOuNull!,
      ],
    );
    await conteneur.read(fournisseurEnregistrerVente).executer(
      DemandeDeVente(
        venteId: "vente-1",
        boutiqueId: session.boutiqueId,
        emplacementId: session.emplacementId,
        utilisateurId: session.utilisateurId,
        role: Role.gerant,
        lignes: const [
          LigneDePanier(
            declinaisonId: DECLINAISON_TEST,
            libelle: "Lait",
            quantite: Quantite(3),
            prixUnitaire: Montant(3500),
          ),
        ],
        modeDePaiement: ModeDePaiement.especes,
      ),
    );
  }

  setUp(() {
    base = creerBaseEnMemoire();
    conteneur = ProviderContainer(
      overrides: [
        fournisseurBaseLocale.overrideWithValue(base),
        fournisseurHorloge.overrideWithValue(HorlogeFixe(maintenant)),
      ],
    );
    addTearDown(() async {
      conteneur.dispose();
      await base.close();
    });
  });

  test("charger liste les ventes du jour et additionne les validees", () async {
    await preparerUneVente();
    await controleur().charger();
    final etat = conteneur.read(fournisseurControleurDHistorique);
    expect(etat.ventes, hasLength(1));
    expect(etat.estEnChargement, isFalse);
    expect(etat.totalDuJour, const Montant(10500));
    expect(etat.nombreDeVentesValidees, 1);
  });

  test("un bon code annule la vente, remet le stock et sort la vente du total", () async {
    await preparerUneVente();
    await controleur().charger();

    final message = await controleur().annuler(
      venteId: "vente-1",
      motif: "Erreur de caisse",
      pin: "4827",
    );

    expect(message, isNull);
    final etat = conteneur.read(fournisseurControleurDHistorique);
    expect(etat.ventes.first.estAnnulee, isTrue);
    expect(etat.totalDuJour, Montant.zero);
    expect(etat.messageDeSucces, contains("à rendre au client"));
    final stock = await conteneur.read(fournisseurDepotDeStock).stockTotal(DECLINAISON_TEST);
    expect(stock, const Quantite(10));
  });

  test("un mauvais code refuse et ne touche ni la vente ni le stock", () async {
    await preparerUneVente();
    await controleur().charger();

    final message = await controleur().annuler(
      venteId: "vente-1",
      motif: "Erreur de caisse",
      pin: "0000",
    );

    expect(message, contains("Code incorrect"));
    expect(conteneur.read(fournisseurControleurDHistorique).ventes.first.estAnnulee, isFalse);
    final stock = await conteneur.read(fournisseurDepotDeStock).stockTotal(DECLINAISON_TEST);
    expect(stock, const Quantite(7));
  });

  test("le motif vide est refuse apres la verification du code", () async {
    await preparerUneVente();
    await controleur().charger();
    final message = await controleur().annuler(venteId: "vente-1", motif: " ", pin: "4827");
    expect(message, contains("motif"));
  });

  test("annuler deux fois la meme vente est refuse", () async {
    await preparerUneVente();
    await controleur().annuler(venteId: "vente-1", motif: "Erreur", pin: "4827");
    final message = await controleur().annuler(venteId: "vente-1", motif: "Erreur", pin: "4827");
    expect(message, contains("déjà annulée"));
    final stock = await conteneur.read(fournisseurDepotDeStock).stockTotal(DECLINAISON_TEST);
    expect(stock, const Quantite(10));
  });

  test("sans session, l'annulation est refusee", () async {
    final message = await controleur().annuler(venteId: "vente-1", motif: "Erreur", pin: "4827");
    expect(message, contains("Session fermée"));
  });

  group("FormatageDHistorique", () {
    test("heure sur deux chiffres", () {
      expect(FormatageDHistorique.heure(DateTime.utc(2026, 10, 21, 9, 5)), "09:05");
    });

    test("quantite en pieces, grammes et kilos", () {
      expect(FormatageDHistorique.quantite(const Quantite(3), 1), "3");
      expect(FormatageDHistorique.quantite(const Quantite(250), 1000), "250 g");
      expect(FormatageDHistorique.quantite(const Quantite(1500), 1000), "1,5 kg");
      expect(FormatageDHistorique.quantite(const Quantite(2000), 1000), "2 kg");
    });
  });
}
