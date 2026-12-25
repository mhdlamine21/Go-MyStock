import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/ligne_de_stock_produit.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/controleur_de_stock.dart";
import "package:go_mystock/fonctionnalites/reception/domaine/entites/demande_de_reception.dart";
import "package:go_mystock/fonctionnalites/reception/domaine/entites/ligne_de_reception.dart";
import "package:go_mystock/fonctionnalites/reception/presentation/etat_de_livraison.dart";
import "package:go_mystock/fonctionnalites/synchronisation/presentation/demandes_de_synchro.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";

class ControleurDeLivraison extends Notifier<EtatDeLivraison> {
  @override
  EtatDeLivraison build() {
    return const EtatDeLivraison();
  }

  Future<List<LigneDeStockProduit>> chercherUnProduit(String texte) async {
    final session = ref.read(fournisseurSession);
    if (session == null) {
      return const [];
    }
    return ref.read(fournisseurDepotDeProduits).listerAvecStock(
      boutiqueId: session.boutiqueId,
      texte: texte,
    );
  }

  void definirLeFournisseur(String fournisseur) {
    state = state.copier(fournisseur: fournisseur);
  }

  // un meme produit peut revenir : deux lots, deux dates de peremption
  void ajouterUneLigne(LigneDeLivraison ligne) {
    state = state.copier(lignes: [...state.lignes, ligne], effacerErreur: true);
  }

  void remplacerUneLigne(int position, LigneDeLivraison ligne) {
    if (position < 0 || position >= state.lignes.length) {
      return;
    }
    final lignes = [...state.lignes];
    lignes[position] = ligne;
    state = state.copier(lignes: lignes, effacerErreur: true);
  }

  void retirerUneLigne(int position) {
    if (position < 0 || position >= state.lignes.length) {
      return;
    }
    final lignes = [...state.lignes];
    lignes.removeAt(position);
    state = state.copier(lignes: lignes, effacerErreur: true);
  }

  void recommencer() {
    state = const EtatDeLivraison();
  }

  // rend true quand la reception est enregistree, sinon le message est pose dans l'etat
  Future<bool> valider() async {
    final session = ref.read(fournisseurSession);
    if (session == null) {
      state = state.copier(messageDErreur: "Session fermée. Reconnectez-vous.");
      return false;
    }
    if (state.estEnEnvoi) {
      return false;
    }
    if (state.estVide) {
      state = state.copier(messageDErreur: "Ajoutez au moins un produit au bon de livraison.");
      return false;
    }
    state = state.copier(estEnEnvoi: true, effacerErreur: true);
    final lignes = <LigneDeReception>[];
    for (final ligne in state.lignes) {
      lignes.add(
        LigneDeReception(
          declinaisonId: ligne.produit.declinaisonId,
          libelle: ligne.produit.libelle,
          nombreDeConditionnements: ligne.quantite.unites,
          coutUnitaire: ligne.coutUnitaire,
          numeroDeLot: ligne.numeroDeLot,
          datePeremption: ligne.datePeremption,
          diviseurDePrix: ligne.produit.unite.diviseurDePrix,
        ),
      );
    }
    final resultat = await ref.read(fournisseurRecevoirMarchandise).executer(
      DemandeDeReception(
        receptionId: ref.read(fournisseurGenerateurDIdentifiants).suivant(),
        boutiqueId: session.boutiqueId,
        emplacementId: session.emplacementId,
        utilisateurId: session.utilisateurId,
        role: session.role,
        lignes: lignes,
        fournisseurNom: state.fournisseur,
      ),
    );
    final erreur = resultat.erreurOuNull;
    if (erreur != null) {
      state = state.copier(estEnEnvoi: false, messageDErreur: _messagePourCode(erreur.code));
      return false;
    }
    state = const EtatDeLivraison();
    ref.read(fournisseurDemandesDeSynchro.notifier).demander();
    // la liste du stock doit montrer tout de suite les quantites recues
    await ref.read(fournisseurControleurDeStock.notifier).charger();
    return true;
  }

  String _messagePourCode(String code) {
    switch (code) {
      case "permission_refusee":
        return "Votre rôle ne permet pas cette action.";
      case "lot_deja_expire":
        return "Une date de péremption est déjà dépassée. Corrigez la ligne concernée.";
    }
    return "Vérifiez les quantités et les prix d'achat de chaque ligne.";
  }
}

final fournisseurControleurDeLivraison = NotifierProvider<ControleurDeLivraison, EtatDeLivraison>(
  ControleurDeLivraison.new,
);
