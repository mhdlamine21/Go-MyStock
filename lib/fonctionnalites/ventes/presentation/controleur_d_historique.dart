import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/authentification/domaine/entites/action_sensible.dart";
import "package:go_mystock/fonctionnalites/authentification/presentation/messages_de_connexion.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/demande_d_annulation.dart";
import "package:go_mystock/fonctionnalites/ventes/presentation/etat_d_historique.dart";
import "package:go_mystock/fonctionnalites/synchronisation/presentation/demandes_de_synchro.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";

// ventes du jour et annulation : les regles restent dans le cas d'usage
class ControleurDHistorique extends Notifier<EtatDHistorique> {
  @override
  EtatDHistorique build() {
    return const EtatDHistorique();
  }

  Future<void> charger() async {
    final session = ref.read(fournisseurSession);
    if (session == null) {
      return;
    }
    final maintenant = ref.read(fournisseurHorloge).maintenant().toUtc();
    final debutDuJour = DateTime.utc(maintenant.year, maintenant.month, maintenant.day);
    final ventes = await ref.read(fournisseurDepotDeVentes).ventesDepuis(
      boutiqueId: session.boutiqueId,
      debut: debutDuJour,
    );
    state = state.copier(ventes: ventes, estEnChargement: false);
  }

  void effacerMessages() {
    state = state.copier(effacerMessages: true);
  }

  // rend null quand tout va bien, sinon le message a afficher dans la feuille
  // le code du gerant est redemande a chaque annulation, meme session ouverte
  Future<String?> annuler({
    required String venteId,
    required String motif,
    required String pin,
  }) async {
    final session = ref.read(fournisseurSession);
    if (session == null) {
      return "Session fermée. Reconnectez-vous.";
    }

    final approbation = await ref.read(fournisseurReauthentifierActionSensible).executer(
      approbateurId: session.utilisateurId,
      pin: pin,
      action: ActionSensible.annulerVente,
    );
    final erreurDApprobation = approbation.erreurOuNull;
    if (erreurDApprobation != null) {
      if (erreurDApprobation.code == "approbation_refusee") {
        return "Seul un gérant peut annuler une vente.";
      }
      final maintenant = ref.read(fournisseurHorloge).maintenant();
      return MessagesDeConnexion.pourErreur(erreurDApprobation, maintenant: maintenant);
    }
    final approbateur = approbation.valeurOuNull!;

    final resultat = await ref.read(fournisseurAnnulerVente).executer(
      DemandeDAnnulation(
        venteId: venteId,
        utilisateurId: approbateur.id,
        role: approbateur.role,
        motif: motif,
      ),
    );
    final erreur = resultat.erreurOuNull;
    if (erreur != null) {
      return _messagePourCode(erreur.code);
    }
    state = state.copier(
      effacerMessages: true,
      messageDeSucces: "Vente annulée, ${resultat.valeurOuNull!.formater()} à rendre au client",
    );
    ref.read(fournisseurDemandesDeSynchro.notifier).demander();
    await charger();
    return null;
  }

  String _messagePourCode(String code) {
    switch (code) {
      case "permission_refusee":
        return "Seul un gérant peut annuler une vente.";
      case "annulation_invalide":
        return "Indiquez le motif de l'annulation.";
      case "vente_introuvable":
        return "Cette vente n'existe plus.";
      case "vente_deja_annulee":
        return "Cette vente est déjà annulée.";
      default:
        return "Annulation impossible. Réessayez.";
    }
  }
}

final fournisseurControleurDHistorique = NotifierProvider<ControleurDHistorique, EtatDHistorique>(
  ControleurDHistorique.new,
);
