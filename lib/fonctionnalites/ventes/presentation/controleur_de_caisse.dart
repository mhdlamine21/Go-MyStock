import "package:flutter/foundation.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/authentification/domaine/entites/action_sensible.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/utilisateur.dart";
import "package:go_mystock/fonctionnalites/authentification/presentation/messages_de_connexion.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/article_de_caisse.dart";
import "package:go_mystock/fonctionnalites/configuration/presentation/prix_automatique.dart";
import "package:go_mystock/fonctionnalites/synchronisation/presentation/demandes_de_synchro.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/demande_de_vente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/erreurs_de_vente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/mode_de_paiement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/panier.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/remise.dart";
import "package:go_mystock/fonctionnalites/ventes/presentation/etat_de_caisse.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/securite/politique_de_permissions.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/types/erreur_metier.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

// orchestre l'ecran : aucune regle metier ici, le panier et le cas d'usage decident
class ControleurDeCaisse extends Notifier<EtatDeCaisse> {
  @override
  EtatDeCaisse build() {
    return const EtatDeCaisse();
  }

  Future<void> rechercher(String texte) async {
    final session = ref.read(fournisseurSession);
    final recherche = texte.trim();
    if (session == null || recherche.isEmpty) {
      state = state.copier(texteRecherche: texte, resultats: const []);
      return;
    }
    state = state.copier(texteRecherche: texte);
    final depot = ref.read(fournisseurDepotDeCatalogue);
    final resultats = await depot.rechercher(boutiqueId: session.boutiqueId, texte: recherche);
    // une recherche plus recente a pu arriver pendant l'attente, on ignore la reponse perimee
    if (state.texteRecherche != texte) {
      return;
    }
    state = state.copier(resultats: resultats);
  }

  // un code-barres scanne ajoute directement l'article, sinon on previent sans bloquer
  Future<void> scannerCodeBarres(String codeBarres) async {
    final session = ref.read(fournisseurSession);
    if (session == null) {
      return;
    }
    final depot = ref.read(fournisseurDepotDeCatalogue);
    final article = await depot.parCodeBarres(
      boutiqueId: session.boutiqueId,
      codeBarres: codeBarres,
    );
    if (article == null) {
      state = state.copier(messageDErreur: "Code-barres inconnu : $codeBarres");
      return;
    }
    ajouterArticle(article);
  }

  void ajouterArticle(ArticleDeCaisse article) {
    final remplirAuto = ref.read(fournisseurPrixAutomatique);
    Montant? prixInitial = Montant.zero;
    if (remplirAuto) {
      prixInitial = null;
    }
    state = state.copier(
      panier: state.panier.avecArticle(article, prix: prixInitial),
      effacerErreur: true,
      effacerDerniereVente: true,
    );
  }

  void changerQuantite(String declinaisonId, Quantite quantite) {
    state = state.copier(panier: state.panier.avecQuantite(declinaisonId, quantite));
  }

  // stock vendable (lots positifs non expires)
  Future<int> stockDisponible(String declinaisonId) async {
    final lots = await ref.read(fournisseurDepotDeStock).lotsDisponibles(declinaisonId);
    final aujourdhui = ref.read(fournisseurHorloge).aujourdhui();
    var disponible = 0;
    for (final lot in lots) {
      if (!lot.lot.estExpire(aujourdhui) && lot.stock.estPositive) {
        disponible += lot.stock.unites;
      }
    }
    return disponible;
  }

  void retirer(String declinaisonId) {
    state = state.copier(panier: state.panier.sans(declinaisonId));
  }

  void changerPrix(String declinaisonId, Montant prix) {
    state = state.copier(
      panier: state.panier.avecPrix(declinaisonId, prix),
      effacerErreur: true,
    );
  }

  void changerTotal(String declinaisonId, Quantite quantite, Montant total) {
    state = state.copier(
      panier: state.panier.avecTotal(declinaisonId, quantite, total),
      effacerErreur: true,
    );
  }

  void appliquerRemise(Remise? remise) {
    state = state.copier(panier: state.panier.avecRemise(remise), effacerErreur: true);
  }

  void choisirModeDePaiement(ModeDePaiement mode) {
    state = state.copier(panier: state.panier.avecModeDePaiement(mode));
  }

  void effacerErreur() {
    state = state.copier(effacerErreur: true);
  }

  void viderLePanier() {
    state = state.copier(panier: const Panier(), effacerErreur: true);
  }

  // rend vrai quand la remise depasse le plafond : l'ecran demande alors le code d'un gerant
  Future<bool> encaisser() async {
    final erreur = await _enregistrer();
    return erreur is RemiseAuDessusDuPlafond ||
        erreur is PrixSousLeMinimum ||
        erreur is VenteAuDelaDuStock;
  }

  // les utilisateurs actifs qui ont le droit d'approuver une remise au-dessus du plafond
  Future<List<Utilisateur>> approbateursPossibles() async {
    final session = ref.read(fournisseurSession);
    if (session == null) {
      return const [];
    }
    final actifs = await ref.read(fournisseurDepotDUtilisateurs).listerActifs(session.boutiqueId);
    return actifs.where((utilisateur) {
      return PolitiqueDePermissions.autorise(utilisateur.role, Permission.accorderRemiseLibre);
    }).toList();
  }

  // le code du gerant est verifie a chaque remise, il n'ouvre pas de session
  // rend null quand tout va bien, sinon le message a montrer dans la feuille
  Future<String?> approuverRemiseEtEncaisser({
    required String approbateurId,
    required String pin,
  }) async {
    final session = ref.read(fournisseurSession);
    if (session == null) {
      return "Session fermée. Reconnectez-vous.";
    }
    final approbation = await ref.read(fournisseurReauthentifierActionSensible).executer(
      approbateurId: approbateurId,
      pin: pin,
      action: ActionSensible.accorderRemiseLibre,
    );
    final erreurDApprobation = approbation.erreurOuNull;
    if (erreurDApprobation != null) {
      if (erreurDApprobation.code == "approbation_refusee") {
        return "Seul un gérant peut approuver cette vente.";
      }
      final maintenant = ref.read(fournisseurHorloge).maintenant();
      return MessagesDeConnexion.pourErreur(erreurDApprobation, maintenant: maintenant);
    }
    final erreur = await _enregistrer(approbateurId: approbateurId);
    if (erreur == null) {
      return null;
    }
    return erreur.message;
  }

  // une panne ne doit pas laisser le bouton en attente
  Future<ErreurMetier?> _enregistrer({String? approbateurId}) async {
    try {
      return await _enregistrerLaVente(approbateurId: approbateurId);
    } catch (erreur) {
      debugPrint("echec de la vente : $erreur");
      state = state.copier(
        estEnEnregistrement: false,
        messageDErreur: "La vente n'a pas pu être enregistrée. Réessayez.",
      );
      return null;
    }
  }

  Future<ErreurMetier?> _enregistrerLaVente({String? approbateurId}) async {
    final session = ref.read(fournisseurSession);
    if (session == null || state.estEnEnregistrement || state.panier.estVide) {
      return null;
    }
    state = state.copier(estEnEnregistrement: true, effacerErreur: true);
    final panier = state.panier;
    final demande = DemandeDeVente(
      venteId: ref.read(fournisseurGenerateurDIdentifiants).suivant(),
      boutiqueId: session.boutiqueId,
      emplacementId: session.emplacementId,
      utilisateurId: session.utilisateurId,
      role: session.role,
      lignes: panier.lignes,
      modeDePaiement: panier.modeDePaiement,
      remise: panier.remise,
      approbateurId: approbateurId,
    );
    final resultat = await ref.read(fournisseurEnregistrerVente).executer(demande);
    final resume = resultat.valeurOuNull;
    if (resume == null) {
      final erreur = resultat.erreurOuNull;
      if (erreur is RemiseAuDessusDuPlafond ||
          erreur is PrixSousLeMinimum ||
          erreur is VenteAuDelaDuStock) {
        // pas de bandeau : l'ecran ouvre la feuille d'approbation
        state = state.copier(estEnEnregistrement: false);
        return erreur;
      }
      final message = erreur?.message ?? "La vente n'a pas pu être enregistrée";
      state = state.copier(estEnEnregistrement: false, messageDErreur: message);
      return erreur;
    }
    // panier vide et recherche remise a zero : le vendeur est pret pour le client suivant
    state = EtatDeCaisse(derniereVente: resume);
    ref.read(fournisseurDemandesDeSynchro.notifier).demander();
    return null;
  }
}

final fournisseurControleurDeCaisse = NotifierProvider<ControleurDeCaisse, EtatDeCaisse>(
  ControleurDeCaisse.new,
);
