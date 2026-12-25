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

// ferme la session et efface tout ce que l'utilisateur precedent a laisse a l'ecran :
// panier, rapports, chiffres du gerant et ecrans ouverts par-dessus la racine
abstract final class VerrouilleurDeSession {
  static void verrouiller(WidgetRef ref) {
    CLE_DE_NAVIGATION.currentState?.popUntil((route) => route.isFirst);
    ref.read(fournisseurSession.notifier).fermer();
    ref.read(fournisseurDestination.notifier).choisir(DestinationPrincipale.accueil);
    ref.invalidate(fournisseurControleurDeCaisse);
    ref.invalidate(fournisseurControleurDeStock);
    ref.invalidate(fournisseurControleurDAccueil);
    ref.invalidate(fournisseurControleurDHistorique);
    ref.invalidate(fournisseurControleurDeRapports);
    ref.invalidate(fournisseurControleurDesUtilisateurs);
  }
}
