import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/catalogue/presentation/controleur_de_stock.dart";
import "package:go_mystock/fonctionnalites/rapports/presentation/controleur_de_rapports.dart";
import "package:go_mystock/fonctionnalites/tableau_de_bord/presentation/controleur_d_accueil.dart";
import "package:go_mystock/fonctionnalites/utilisateurs/presentation/controleur_des_utilisateurs.dart";
import "package:go_mystock/fonctionnalites/ventes/presentation/controleur_d_historique.dart";
import "package:go_mystock/fonctionnalites/ventes/presentation/controleur_de_caisse.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/navigation/cle_de_navigation.dart";
import "package:go_mystock/noyau/navigation/destination_courante.dart";
import "package:go_mystock/noyau/navigation/destination_principale.dart";

// ferme la session :
// - verrouillage simple (arriere-plan ou bouton) : garde l'ecran et le panier pour le meme utilisateur
// - si un autre utilisateur se reconnecte ensuite, tout est efface pour proteger les donnees
abstract final class VerrouilleurDeSession {
  static String? _dernierUtilisateurId;

  static void verrouiller(WidgetRef ref) {
    final session = ref.read(fournisseurSession);
    if (session != null) {
      _dernierUtilisateurId = session.utilisateurId;
    }
    ref.read(fournisseurSession.notifier).fermer();
    CLE_DE_NAVIGATION.currentState?.popUntil((route) => route.isFirst);
    ref.read(fournisseurDestination.notifier).choisir(DestinationPrincipale.accueil);
    ref.invalidate(fournisseurControleurDeCaisse);
    ref.invalidate(fournisseurControleurDeStock);
    ref.invalidate(fournisseurControleurDAccueil);
    ref.invalidate(fournisseurControleurDHistorique);
    ref.invalidate(fournisseurControleurDeRapports);
    ref.invalidate(fournisseurControleurDesUtilisateurs);
  }

  // verrouillage automatique en quittant l'application : garde l'ecran et le panier
  static void verrouillerEnArrierePlan(WidgetRef ref) {
    final session = ref.read(fournisseurSession);
    if (session == null) {
      return;
    }
    _dernierUtilisateurId = session.utilisateurId;
    ref.read(fournisseurSession.notifier).fermer();
  }

  // si un autre utilisateur se connecte apres verrouillage, efface tout ce qui appartenait au precedent
  static void preparerPourNouvelleSession(WidgetRef ref, String nouvelUtilisateurId) {
    final precedent = _dernierUtilisateurId;
    _dernierUtilisateurId = nouvelUtilisateurId;
    if (precedent != null && precedent != nouvelUtilisateurId) {
      CLE_DE_NAVIGATION.currentState?.popUntil((route) => route.isFirst);
      ref.read(fournisseurDestination.notifier).choisir(DestinationPrincipale.accueil);
      ref.invalidate(fournisseurControleurDeCaisse);
      ref.invalidate(fournisseurControleurDeStock);
      ref.invalidate(fournisseurControleurDAccueil);
      ref.invalidate(fournisseurControleurDHistorique);
      ref.invalidate(fournisseurControleurDeRapports);
      ref.invalidate(fournisseurControleurDesUtilisateurs);
    }
  }
}
