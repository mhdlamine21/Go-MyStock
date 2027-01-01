import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/demande_de_modification.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/demande_de_produit.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/fiche_de_produit.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/ligne_de_stock_produit.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/reglage_de_vente.dart";
import "package:go_mystock/fonctionnalites/catalogue/donnees/depot_de_reglages_de_vente.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/etat_de_stock.dart";
import "package:go_mystock/fonctionnalites/inventaire/domaine/entites/inventaire.dart";
import "package:go_mystock/fonctionnalites/pertes/domaine/entites/demande_de_perte.dart";
import "package:go_mystock/fonctionnalites/reception/domaine/entites/demande_de_reception.dart";
import "package:go_mystock/fonctionnalites/reception/domaine/entites/ligne_de_reception.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/lot.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/fonctionnalites/synchronisation/presentation/demandes_de_synchro.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

// liste de stock et actions du magasinier : les regles restent dans les cas d'usage
class ControleurDeStock extends Notifier<EtatDeStock> {
  @override
  EtatDeStock build() {
    return const EtatDeStock();
  }

  Future<void> charger() async {
    final session = ref.read(fournisseurSession);
    if (session == null) {
      return;
    }
    final texte = state.texteRecherche;
    final lignes = await ref.read(fournisseurDepotDeProduits).listerAvecStock(
      boutiqueId: session.boutiqueId,
      texte: texte,
    );
    // une frappe plus recente a pu arriver pendant la lecture : on ignore la reponse perimee
    if (state.texteRecherche != texte) {
      return;
    }
    state = state.copier(lignes: lignes, estEnChargement: false);
  }

  Future<void> rechercher(String texte) async {
    state = state.copier(texteRecherche: texte);
    await charger();
  }

  void effacerMessages() {
    state = state.copier(effacerMessages: true);
  }

  // rend null quand tout va bien, sinon le message a afficher dans le formulaire
  Future<String?> creerProduit(DemandeDeProduit demande, {ReglageDeVente? reglage}) async {
    final resultat = await creerProduitAvecId(demande, reglage: reglage);
    return resultat.erreur;
  }

  Future<({String? erreur, String? declinaisonId})> creerProduitAvecId(
    DemandeDeProduit demande, {
    ReglageDeVente? reglage,
  }) async {
    final resultat = await ref.read(fournisseurCreerProduit).executer(demande);
    final erreur = resultat.erreurOuNull;
    if (erreur != null) {
      return (erreur: _messagePourCode(erreur.code), declinaisonId: null);
    }
    final declinaisonId = resultat.valeurOuNull!;
    if (reglage != null) {
      await ref.read(fournisseurReglagesDeVente).enregistrer(declinaisonId, reglage);
    }
    state = state.copier(
      effacerMessages: true,
      messageDeSucces: "Produit « ${demande.nom.trim()} » créé",
    );
    ref.read(fournisseurDemandesDeSynchro.notifier).demander();
    await charger();
    return (erreur: null, declinaisonId: declinaisonId);
  }

  Future<FicheDeProduit?> ficheDuProduit(String declinaisonId) {
    return ref.read(fournisseurDepotDeProduits).trouverFiche(declinaisonId);
  }

  // le prix change pour les ventes a venir, les ventes passees gardent le leur
  Future<String?> modifierProduit(DemandeDeModification demande, {ReglageDeVente? reglage}) async {
    final resultat = await ref.read(fournisseurModifierProduit).executer(demande);
    final erreur = resultat.erreurOuNull;
    if (erreur != null) {
      return _messagePourCode(erreur.code);
    }
    if (reglage != null) {
      await ref.read(fournisseurReglagesDeVente).enregistrer(demande.declinaisonId, reglage);
    }
    state = state.copier(
      effacerMessages: true,
      messageDeSucces: "Produit « ${demande.nom.trim()} » modifié",
    );
    ref.read(fournisseurDemandesDeSynchro.notifier).demander();
    await charger();
    return null;
  }

  Future<String?> archiverProduit(FicheDeProduit fiche) async {
    final session = ref.read(fournisseurSession);
    if (session == null) {
      return "Session fermée. Reconnectez-vous.";
    }
    final resultat = await ref.read(fournisseurArchiverProduit).executer(
      declinaisonId: fiche.declinaisonId,
      boutiqueId: session.boutiqueId,
      role: session.role,
    );
    final erreur = resultat.erreurOuNull;
    if (erreur != null) {
      return _messagePourCode(erreur.code);
    }
    state = state.copier(
      effacerMessages: true,
      messageDeSucces: "Produit « ${fiche.nom} » archivé",
    );
    ref.read(fournisseurDemandesDeSynchro.notifier).demander();
    await charger();
    return null;
  }

  Future<String?> receptionner({
    required LigneDeStockProduit produit,
    required Quantite quantite,
    required Montant coutUnitaire,
    DateCalendaire? datePeremption,
    String? numeroDeLot,
  }) async {
    final session = ref.read(fournisseurSession);
    if (session == null) {
      return "Session fermée. Reconnectez-vous.";
    }
    final reglage = await ref.read(fournisseurReglagesDeVente).lire(produit.declinaisonId);
    final expirationObligatoire = reglage?.aDateExpiration ?? false;
    final demande = DemandeDeReception(
      receptionId: ref.read(fournisseurGenerateurDIdentifiants).suivant(),
      boutiqueId: session.boutiqueId,
      emplacementId: session.emplacementId,
      utilisateurId: session.utilisateurId,
      role: session.role,
      lignes: [
        LigneDeReception(
          declinaisonId: produit.declinaisonId,
          libelle: produit.libelle,
          nombreDeConditionnements: quantite.unites,
          coutUnitaire: coutUnitaire,
          numeroDeLot: numeroDeLot,
          datePeremption: datePeremption,
          diviseurDePrix: produit.unite.diviseurDePrix,
          dateExpirationObligatoire: expirationObligatoire,
        ),
      ],
    );
    final resultat = await ref.read(fournisseurRecevoirMarchandise).executer(demande);
    final erreur = resultat.erreurOuNull;
    if (erreur != null) {
      return _messagePourCode(erreur.code);
    }
    state = state.copier(
      effacerMessages: true,
      messageDeSucces: "Réception enregistrée pour ${produit.libelle}",
    );
    ref.read(fournisseurDemandesDeSynchro.notifier).demander();
    await charger();
    return null;
  }

  // perte, casse ou don : le motif est obligatoire et nourrit le rapport des pertes
  Future<String?> declarerPerte({
    required LigneDeStockProduit produit,
    required Quantite quantite,
    required TypeDeMouvement type,
    required String motif,
  }) async {
    final session = ref.read(fournisseurSession);
    if (session == null) {
      return "Session fermée. Reconnectez-vous.";
    }
    final resultat = await ref.read(fournisseurDeclarerPerte).executer(
      DemandeDePerte(
        operationId: ref.read(fournisseurGenerateurDIdentifiants).suivant(),
        boutiqueId: session.boutiqueId,
        emplacementId: session.emplacementId,
        utilisateurId: session.utilisateurId,
        role: session.role,
        declinaisonId: produit.declinaisonId,
        quantite: quantite,
        type: type,
        motif: motif,
      ),
    );
    final erreur = resultat.erreurOuNull;
    if (erreur != null) {
      return _messagePourCode(erreur.code);
    }
    state = state.copier(
      effacerMessages: true,
      messageDeSucces: "Perte enregistrée pour ${produit.libelle}",
    );
    ref.read(fournisseurDemandesDeSynchro.notifier).demander();
    await charger();
    return null;
  }

  Future<List<LotDisponible>> lotsDuProduit(String declinaisonId) {
    return ref.read(fournisseurDepotDeStock).lotsDisponibles(declinaisonId);
  }

  // comptages : quantite comptee par identifiant de lot, seuls les lots saisis sont corriges
  Future<String?> enregistrerInventaire({
    required LigneDeStockProduit produit,
    required Map<String, Quantite> comptages,
  }) async {
    final session = ref.read(fournisseurSession);
    if (session == null) {
      return "Session fermée. Reconnectez-vous.";
    }
    final resultat = await ref.read(fournisseurEnregistrerInventaire).executer(
      DemandeDInventaire(
        inventaireId: ref.read(fournisseurGenerateurDIdentifiants).suivant(),
        boutiqueId: session.boutiqueId,
        emplacementId: session.emplacementId,
        utilisateurId: session.utilisateurId,
        role: session.role,
        lignes: [
          for (final entree in comptages.entries)
            LigneDeComptage(
              declinaisonId: produit.declinaisonId,
              lotId: entree.key,
              quantiteComptee: entree.value,
            ),
        ],
      ),
    );
    final erreur = resultat.erreurOuNull;
    if (erreur != null) {
      return _messagePourCode(erreur.code);
    }
    final corriges = resultat.valeurOuNull?.ecartsNonNuls.length ?? 0;
    state = state.copier(
      effacerMessages: true,
      messageDeSucces: _messageDInventaire(produit.libelle, corriges),
    );
    ref.read(fournisseurDemandesDeSynchro.notifier).demander();
    await charger();
    return null;
  }

  String _messageDInventaire(String libelle, int corriges) {
    if (corriges == 0) {
      return "Inventaire de $libelle : aucun écart";
    }
    if (corriges == 1) {
      return "Inventaire de $libelle : 1 écart corrigé";
    }
    return "Inventaire de $libelle : $corriges écarts corrigés";
  }

  // les messages du domaine sont techniques : le commercant lit des phrases accentuees
  String _messagePourCode(String code) {
    switch (code) {
      case "permission_refusee":
        return "Votre rôle ne permet pas cette action.";
      case "produit_invalide":
        return "Vérifiez le nom et le prix de vente (supérieur à 0).";
      case "code_barres_deja_utilise":
        return "Ce code-barres appartient déjà à un autre produit.";
      case "produit_en_stock":
        return "Il reste du stock. Déclarez une perte ou faites un inventaire avant d'archiver.";
      case "produit_inconnu":
        return "Ce produit n'existe plus.";
      case "lot_deja_expire":
        return "Cette date de péremption est déjà dépassée.";
      case "perte_invalide":
        return "Vérifiez la quantité et indiquez un motif.";
      case "stock_insuffisant":
        return "Cette quantité dépasse le stock disponible.";
      case "inventaire_invalide":
        return "Vérifiez les quantités comptées.";
      case "lot_inconnu":
        return "Ce lot n'existe plus. Rouvrez l'inventaire.";
      case "reception_invalide":
        return "Vérifiez la quantité et le prix d'achat.";
      default:
        return "Action impossible. Réessayez.";
    }
  }
}

final fournisseurControleurDeStock = NotifierProvider<ControleurDeStock, EtatDeStock>(
  ControleurDeStock.new,
);
