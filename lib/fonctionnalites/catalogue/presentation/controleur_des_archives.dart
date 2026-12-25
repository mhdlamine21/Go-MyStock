import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/fiche_de_produit.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/controleur_de_stock.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/etat_des_archives.dart";
import "package:go_mystock/fonctionnalites/synchronisation/presentation/demandes_de_synchro.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";

class ControleurDesArchives extends Notifier<EtatDesArchives> {
  @override
  EtatDesArchives build() {
    return const EtatDesArchives();
  }

  Future<void> charger() async {
    final session = ref.read(fournisseurSession);
    if (session == null) {
      return;
    }
    final produits = await ref.read(fournisseurDepotDeProduits).listerArchives(session.boutiqueId);
    state = state.copier(produits: produits, estEnChargement: false);
  }

  void effacerMessages() {
    state = state.copier(effacerMessages: true);
  }

  // rend null quand tout va bien, sinon le message est aussi pose dans l'etat
  Future<String?> restaurer(FicheDeProduit fiche) async {
    final session = ref.read(fournisseurSession);
    if (session == null) {
      return "Session fermée. Reconnectez-vous.";
    }
    final resultat = await ref.read(fournisseurRestaurerProduit).executer(
      declinaisonId: fiche.declinaisonId,
      boutiqueId: session.boutiqueId,
      role: session.role,
    );
    final erreur = resultat.erreurOuNull;
    if (erreur != null) {
      var message = "Ce produit n'existe plus.";
      if (erreur.code == "permission_refusee") {
        message = "Votre rôle ne permet pas cette action.";
      }
      state = state.copier(effacerMessages: true, messageDErreur: message);
      return message;
    }
    state = state.copier(
      effacerMessages: true,
      messageDeSucces: "Produit « ${fiche.nom} » restauré",
    );
    ref.read(fournisseurDemandesDeSynchro.notifier).demander();
    await charger();
    // la liste du stock doit montrer tout de suite le produit revenu
    await ref.read(fournisseurControleurDeStock.notifier).charger();
    return null;
  }
}

final fournisseurControleurDesArchives = NotifierProvider<ControleurDesArchives, EtatDesArchives>(
  ControleurDesArchives.new,
);
