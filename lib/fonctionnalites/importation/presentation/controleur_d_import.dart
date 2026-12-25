import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/catalogue/presentation/controleur_de_stock.dart";
import "package:go_mystock/fonctionnalites/importation/presentation/choisisseur_de_fichier.dart";
import "package:go_mystock/fonctionnalites/importation/presentation/etat_d_import.dart";
import "package:go_mystock/fonctionnalites/importation/presentation/libelles_d_import.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";

class ControleurDImport extends Notifier<EtatDImport> {
  @override
  EtatDImport build() {
    return const EtatDImport();
  }

  Future<void> choisirUnFichier() async {
    final texte = await ref.read(fournisseurChoisisseurDeFichier)();
    if (texte == null) {
      return;
    }
    analyser(texte);
  }

  // l'aperçu ne touche pas au catalogue
  void analyser(String texte) {
    final session = ref.read(fournisseurSession);
    if (session == null) {
      state = state.copier(messageDErreur: "Session fermée. Reconnectez-vous.");
      return;
    }
    final resultat = ref.read(fournisseurImporterProduits).apercu(
      texte: texte,
      role: session.role,
    );
    final erreur = resultat.erreurOuNull;
    final apercu = resultat.valeurOuNull;
    if (erreur != null || apercu == null) {
      var code = "";
      if (erreur != null) {
        code = erreur.code;
      }
      state = EtatDImport(messageDErreur: LibellesDImport.pourFichier(code));
      return;
    }
    state = EtatDImport(apercu: apercu);
  }

  Future<void> confirmer() async {
    final session = ref.read(fournisseurSession);
    final apercu = state.apercu;
    if (session == null || apercu == null || !apercu.peutImporter || state.estEnTravail) {
      return;
    }
    state = state.copier(estEnTravail: true, effacerErreur: true);
    final resultat = await ref.read(fournisseurImporterProduits).importer(
      boutiqueId: session.boutiqueId,
      role: session.role,
      produits: apercu.produits,
    );
    final bilan = resultat.valeurOuNull;
    if (bilan == null) {
      state = state.copier(
        estEnTravail: false,
        messageDErreur: LibellesDImport.pourFichier("permission_refusee"),
      );
      return;
    }
    state = EtatDImport(bilan: bilan);
    // la liste du stock doit montrer tout de suite les produits arrives
    await ref.read(fournisseurControleurDeStock.notifier).charger();
  }

  void recommencer() {
    state = const EtatDImport();
  }
}

final fournisseurControleurDImport = NotifierProvider<ControleurDImport, EtatDImport>(
  ControleurDImport.new,
);
