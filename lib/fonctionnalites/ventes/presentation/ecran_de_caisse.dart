import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/authentification/domaine/entites/action_sensible.dart";
import "package:go_mystock/fonctionnalites/authentification/presentation/libelles_de_role.dart";
import "package:go_mystock/fonctionnalites/authentification/presentation/messages_de_connexion.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/article_de_caisse.dart";
import "package:go_mystock/fonctionnalites/catalogue/donnees/depot_de_conditionnements_local.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/formatage_de_stock.dart";
import "package:go_mystock/fonctionnalites/credit/domaine/entites/client_credit.dart";
import "package:go_mystock/fonctionnalites/credit/donnees/executeur_vente_credit_local.dart";
import "package:go_mystock/fonctionnalites/credit/presentation/feuille_encaissement_credit.dart";
import "package:go_mystock/fonctionnalites/facturation/domaine/entites/facture.dart";
import "package:go_mystock/fonctionnalites/facturation/presentation/ecran_de_facture.dart";
import "package:go_mystock/fonctionnalites/scan/presentation/bouton_de_scan.dart";
import "package:go_mystock/fonctionnalites/synchronisation/presentation/demandes_de_synchro.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/demande_de_vente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/erreurs_de_vente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/ligne_de_panier.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente.dart";
import "package:go_mystock/fonctionnalites/ventes/presentation/composants_de_caisse.dart";
import "package:go_mystock/fonctionnalites/ventes/presentation/controleur_de_caisse.dart";
import "package:go_mystock/fonctionnalites/ventes/presentation/etat_de_caisse.dart";
import "package:go_mystock/fonctionnalites/ventes/presentation/fenetre_d_article.dart";
import "package:go_mystock/fonctionnalites/ventes/presentation/feuille_d_approbation_de_remise.dart";
import "package:go_mystock/fonctionnalites/ventes/presentation/formatage_d_historique.dart";
import "package:go_mystock/noyau/composants/bandeau_erreur.dart";
import "package:go_mystock/noyau/composants/bouton_principal.dart";
import "package:go_mystock/noyau/composants/etat_vide.dart";
import "package:go_mystock/noyau/composants/icone_go_mystock.dart";
import "package:go_mystock/noyau/composants/nom_icone.dart";
import "package:go_mystock/noyau/composants/pastille_statut.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/securite/politique_de_permissions.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/theme/classe_de_largeur.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

// caisse : recherche et panier cote a cote des 600 dp, empiles en dessous
class EcranDeCaisse extends ConsumerStatefulWidget {
  const EcranDeCaisse({super.key});

  @override
  ConsumerState<EcranDeCaisse> createState() => _EtatEcranDeCaisse();
}

class _EtatEcranDeCaisse extends ConsumerState<EcranDeCaisse> {
  final TextEditingController _controleurDeRecherche = TextEditingController();

  @override
  void dispose() {
    _controleurDeRecherche.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(fournisseurSession);
    if (session == null) {
      return const EtatVide(
        icone: NomIcone.cadenas,
        titre: "Connexion requise",
        message: "Connectez-vous pour ouvrir la caisse.",
      );
    }
    final etat = ref.watch(fournisseurControleurDeCaisse);
    final controleur = ref.read(fournisseurControleurDeCaisse.notifier);
    // la fenetre s'ouvre automatiquement seulement si le prix est encore a saisir
    ref.listen(fournisseurControleurDeCaisse, (avant, apres) {
      final anciens = avant?.panier.lignes.map((ligne) => ligne.declinaisonId).toSet() ?? {};
      for (final ligne in apres.panier.lignes) {
        if (!anciens.contains(ligne.declinaisonId) && ligne.prixASaisir) {
          _ouvrirLArticle(controleur, ligne);
          return;
        }
      }
    });
    return LayoutBuilder(
      builder: (context, contraintes) {
        final classe = ClasseDeLargeur.depuisLargeur(contraintes.maxWidth);
        final marge = EdgeInsets.all(classe.margeEcran);
        final recherche = _zoneDeRecherche(etat, controleur);
        final panier = _zoneDuPanier(etat, controleur);
        if (classe.aRailLateral) {
          return Padding(
            padding: marge,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: recherche),
                const SizedBox(width: ESPACE_16),
                Expanded(child: panier),
              ],
            ),
          );
        }
        return Padding(
          padding: marge,
          child: Column(
            children: [
              _champDeRecherche(controleur),
              const SizedBox(height: ESPACE_12),
              Expanded(child: _contenuCompact(etat, controleur)),
              _pied(etat, controleur),
            ],
          ),
        );
      },
    );
  }

  // sur smartphone : les resultats remplacent le panier pendant la recherche
  Widget _contenuCompact(EtatDeCaisse etat, ControleurDeCaisse controleur) {
    if (etat.texteRecherche.trim().isNotEmpty) {
      return _listeDeResultats(etat, controleur);
    }
    return _listeDuPanier(etat, controleur);
  }

  Widget _zoneDeRecherche(EtatDeCaisse etat, ControleurDeCaisse controleur) {
    return Column(
      children: [
        _champDeRecherche(controleur),
        const SizedBox(height: ESPACE_12),
        Expanded(child: _listeDeResultats(etat, controleur)),
      ],
    );
  }

  Widget _zoneDuPanier(EtatDeCaisse etat, ControleurDeCaisse controleur) {
    return Column(
      children: [
        Expanded(child: _listeDuPanier(etat, controleur)),
        _pied(etat, controleur),
      ],
    );
  }

  Widget _champDeRecherche(ControleurDeCaisse controleur) {
    final jetons = context.jetons;
    return TextField(
      controller: _controleurDeRecherche,
      onChanged: controleur.rechercher,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: "Nom du produit ou code-barres",
        suffixIcon: BoutonDeScan(surCode: controleur.scannerCodeBarres),
        prefixIcon: Padding(
          padding: const EdgeInsets.all(ESPACE_12),
          child: IconeGoMyStock(NomIcone.recherche, couleur: jetons.texteDoux),
        ),
      ),
    );
  }

  Widget _listeDeResultats(EtatDeCaisse etat, ControleurDeCaisse controleur) {
    if (etat.texteRecherche.trim().isEmpty) {
      return const EtatVide(
        icone: NomIcone.recherche,
        titre: "Cherchez un produit",
        message: "Tapez un nom ou un code-barres pour l'ajouter au panier.",
      );
    }
    if (etat.resultats.isEmpty) {
      return const EtatVide(
        icone: NomIcone.produits,
        titre: "Aucun produit trouvé",
        message: "Vérifiez l'orthographe ou le code-barres.",
      );
    }
    return ListView.separated(
      itemCount: etat.resultats.length,
      separatorBuilder: (_, _) => const SizedBox(height: ESPACE_4),
      itemBuilder: (context, indice) {
        final article = etat.resultats[indice];
        return TuileDArticle(
          article: article,
          auClic: () => _ajouter(controleur, article),
        );
      },
    );
  }

  // l'article est ajoute puis la recherche est videe : on enchaine le client suivant sans effort
  void _ajouter(ControleurDeCaisse controleur, ArticleDeCaisse article) {
    controleur.ajouterArticle(article);
    _controleurDeRecherche.clear();
    controleur.rechercher("");
  }

  Widget _listeDuPanier(EtatDeCaisse etat, ControleurDeCaisse controleur) {
    final vente = etat.derniereVente;
    if (etat.panier.estVide) {
      if (vente != null) {
        return _confirmation(vente.vente, vente.aDesAnomalies);
      }
      return const EtatVide(
        icone: NomIcone.vente,
        titre: "Panier vide",
        message: "Ajoutez un produit pour commencer la vente.",
      );
    }
    final lignes = etat.panier.lignes;
    return ListView.separated(
      itemCount: lignes.length,
      separatorBuilder: (_, _) => const SizedBox(height: ESPACE_8),
      itemBuilder: (context, indice) {
        return _ligne(lignes[indice], controleur);
      },
    );
  }

  Widget _ligne(LigneDePanier ligne, ControleurDeCaisse controleur) {
    final pas = _pasPourLigne(ligne);
    return LigneDuPanierTuile(
      ligne: ligne,
      pas: pas,
      surChangement: (quantite) => _changerQuantite(controleur, ligne, quantite),
      surSuppression: () => controleur.retirer(ligne.declinaisonId),
      surPrix: (prix) => controleur.changerPrix(ligne.declinaisonId, prix),
      surTotal: (quantite, total) => controleur.changerTotal(ligne.declinaisonId, quantite, total),
      surOuverture: () => _ouvrirLArticle(controleur, ligne),
    );
  }

  Future<bool> _autoriserQuantite(
    ControleurDeCaisse controleur,
    LigneDePanier ligne,
    Quantite demandee,
  ) async {
    if (demandee.unites <= ligne.quantite.unites) {
      return true;
    }
    final disponible = await controleur.stockDisponible(ligne.declinaisonId);
    if (demandee.unites <= disponible) {
      return true;
    }
    if (!mounted) {
      return false;
    }
    final reste = FormatageDeStock.quantite(Quantite(disponible), ligne.uniteDeBase);
    final session = ref.read(fournisseurSession);
    final peutDepasser = session != null &&
        PolitiqueDePermissions.autorise(session.role, Permission.accorderRemiseLibre);
    if (!peutDepasser) {
      if (disponible > 0 && ligne.quantite.unites < disponible) {
        controleur.changerQuantite(ligne.declinaisonId, Quantite(disponible));
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Il reste $reste.")),
      );
      return false;
    }
    final confirme = await showDialog<bool>(
      context: context,
      builder: (dialogue) => AlertDialog(
        title: const Text("Stock insuffisant"),
        content: Text("Il reste $reste pour « ${ligne.libelle} ». Ajouter quand même ?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogue).pop(false),
            child: const Text("Annuler"),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogue).pop(true),
            child: const Text("Ajouter quand même"),
          ),
        ],
      ),
    );
    return confirme ?? false;
  }

  Future<void> _changerQuantite(
    ControleurDeCaisse controleur,
    LigneDePanier ligne,
    Quantite quantite,
  ) async {
    final autorise = await _autoriserQuantite(controleur, ligne, quantite);
    if (!autorise) {
      return;
    }
    controleur.changerQuantite(ligne.declinaisonId, quantite);
  }

  Future<void> _ouvrirLArticle(ControleurDeCaisse controleur, LigneDePanier ligne) async {
    final session = ref.read(fournisseurSession);
    final peutDepasser = session != null &&
        PolitiqueDePermissions.autorise(session.role, Permission.accorderRemiseLibre);
    final disponible = await controleur.stockDisponible(ligne.declinaisonId);
    final conds = await ref
        .read(fournisseurDepotDeConditionnements)
        .lister(ligne.declinaisonId);
    if (!mounted) {
      return;
    }
    final saisie = await showDialog<SaisieDArticle>(
      context: context,
      builder: (_) => FenetreDArticle(
        ligne: ligne,
        stockDisponible: disponible,
        peutDepasserStock: peutDepasser,
        conditionnements: conds,
      ),
    );
    if (saisie == null) {
      return;
    }
    final autorise = await _autoriserQuantite(controleur, ligne, saisie.quantite);
    if (!autorise) {
      return;
    }
    final total = saisie.total;
    if (total != null) {
      controleur.changerTotal(ligne.declinaisonId, saisie.quantite, total);
    } else {
      controleur.changerQuantite(ligne.declinaisonId, saisie.quantite);
      controleur.changerPrix(ligne.declinaisonId, saisie.prix);
    }
  }

  // une ligne au poids avance de 100 g, une ligne en pieces d'une piece
  Quantite _pasPourLigne(LigneDePanier ligne) {
    if (ligne.diviseurDePrix == 1) {
      return const Quantite(1);
    }
    return Quantite(ligne.diviseurDePrix ~/ 10);
  }

  Future<void> _ouvrirFacture(Vente vente) async {
    final base = ref.read(fournisseurBaseLocale);
    final boutique = await (base.select(base.boutiques)
          ..where((table) => table.id.equals(vente.boutiqueId)))
        .getSingleOrNull();
    final utilisateur = await (base.select(base.utilisateurs)
          ..where((table) => table.id.equals(vente.utilisateurId)))
        .getSingleOrNull();
    final session = ref.read(fournisseurSession);
    final nomBoutique = boutique?.nom ?? "Go MyStock";
    final client = vente.clientNom ?? "Client comptoir";
    final nomCaissier = utilisateur?.nom ?? session?.nomAffiche;
    final roleCaissier = LibellesDeRole.pour(utilisateur?.role ?? session?.role ?? Role.vendeur);
    final facture = FactureBoutique(
      numero: vente.id,
      nomBoutique: nomBoutique,
      nomClient: client,
      nomCaissier: nomCaissier,
      roleCaissier: roleCaissier,
      dateEmission: vente.creeLe,
      remise: vente.remiseMontant,
      montantPaye: vente.total,
      lignes: [
        for (final ligne in vente.lignes)
          LigneDeFacture(
            libelle: ligne.libelle,
            quantite: ligne.quantite.unites,
            prixUnitaire: ligne.prixUnitaire,
            diviseurDePrix: ligne.diviseurDePrix,
            unite: FormatageDHistorique.quantite(ligne.quantite, ligne.diviseurDePrix),
            totalConvenu: ligne.totalLigne,
          ),
      ],
    );
    if (!mounted) {
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => EcranDeFacture(facture: facture)),
    );
  }

  Widget _confirmation(Vente vente, bool aDesAnomalies) {
    final jetons = context.jetons;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconeGoMyStock(NomIcone.succes, taille: 48, couleur: jetons.succes),
          const SizedBox(height: ESPACE_12),
          Text(
            "Vente enregistrée",
            style: JetonsTypographie.titre2.copyWith(color: jetons.texte),
          ),
          const SizedBox(height: ESPACE_4),
          Text(
            vente.total.formater(),
            style: JetonsTypographie.chiffreKpi.copyWith(color: jetons.texte),
          ),
          if (aDesAnomalies) ...[
            const SizedBox(height: ESPACE_12),
            const PastilleStatut(
              texte: "Stock insuffisant : accord du gérant requis",
              type: TypeDePastille.avertissement,
            ),
          ],
          const SizedBox(height: ESPACE_16),
          OutlinedButton.icon(
            onPressed: () => _ouvrirFacture(vente),
            icon: const Icon(Icons.receipt_long_outlined),
            label: const Text("Voir la facture"),
          ),
        ],
      ),
    );
  }

  Widget _pied(EtatDeCaisse etat, ControleurDeCaisse controleur) {
    final jetons = context.jetons;
    final totaux = etat.panier.totaux.valeurOuNull;
    final message = etat.messageDErreur;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (message != null) ...[
          BandeauErreur(
            message: message,
            libelleAction: "Fermer",
            surAction: controleur.effacerErreur,
          ),
          const SizedBox(height: ESPACE_8),
        ],
        if (!etat.panier.estVide) ...[
          SelecteurDeModeDePaiement(
            mode: etat.panier.modeDePaiement,
            surChoix: controleur.choisirModeDePaiement,
          ),
          const SizedBox(height: ESPACE_8),
          Row(
            children: [
              Text("Total", style: JetonsTypographie.titre3.copyWith(color: jetons.texteDoux)),
              const Spacer(),
              Text(
                _texteDuTotal(totaux?.total.formater()),
                style: JetonsTypographie.affichage.copyWith(color: jetons.texte),
              ),
            ],
          ),
          const SizedBox(height: ESPACE_12),
          SizedBox(
            width: double.infinity,
            child: BoutonPrincipal(
              libelle: "Encaisser",
              icone: NomIcone.valider,
              estEnChargement: etat.estEnEnregistrement,
              auClic: () => _encaisser(controleur),
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _encaisser(ControleurDeCaisse controleur) async {
    final etat = ref.read(fournisseurControleurDeCaisse);
    final totaux = etat.panier.totaux.valeurOuNull;
    final session = ref.read(fournisseurSession);
    if (totaux == null || session == null) {
      return;
    }
    if (PolitiqueDePermissions.autorise(session.role, Permission.accorderRemiseLibre)) {
      final confirme = await _confirmerSiDepassement();
      if (!confirme || !mounted) {
        return;
      }
    }

    final lignesPanier = List<LigneDePanier>.from(etat.panier.lignes);
    final saisie = await showModalBottomSheet<SaisieEncaissement>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => FeuilleEncaissementCredit(
        total: totaux.total,
        lignes: lignesPanier,
      ),
    );
    if (saisie == null || !mounted) {
      return;
    }

    final parametres = await ref.read(fournisseurGererLesParametres).lire(session.boutiqueId);
    final plafondDefaut = parametres?.plafondCreditParDefaut ?? 0;
    final venteId = ref.read(fournisseurGenerateurDIdentifiants).suivant();

    Future<({bool exigeAccord, String? erreur, ResumeDeVente? resume})> tenter({
      String? approbateurId,
    }) async {
      final demande = DemandeDeVente(
        venteId: venteId,
        boutiqueId: session.boutiqueId,
        emplacementId: session.emplacementId,
        utilisateurId: session.utilisateurId,
        role: session.role,
        lignes: lignesPanier,
        modeDePaiement: etat.panier.modeDePaiement,
        remise: etat.panier.remise,
        approbateurId: approbateurId,
      );
      final resultat = await ref.read(fournisseurEnregistrerVenteAvecCredit).executer(
        demande: demande,
        montantRecu: saisie.calcul.montantRecu,
        idsPrioritaires: saisie.idsPrioritaires,
        clientNom: saisie.clientNom,
        clientTelephone: saisie.clientTelephone,
        plafondParDefaut: Montant(plafondDefaut),
      );
      final valeur = resultat.valeurOuNull;
      if (valeur != null) {
        return (exigeAccord: false, erreur: null, resume: valeur.resume);
      }
      final err = resultat.erreurOuNull;
      final exige = err is RemiseAuDessusDuPlafond ||
          err is PrixSousLeMinimum ||
          err is VenteAuDelaDuStock ||
          err is PlafondCreditDepasse;
      return (exigeAccord: exige, erreur: err?.message, resume: null);
    }

    // une seule transaction atomique : vente, lignes, stock, client et dette
    final premierEssai = await tenter();
    if (!mounted) {
      return;
    }
    if (premierEssai.resume != null) {
      controleur.viderLePanier();
      ref.read(fournisseurDemandesDeSynchro.notifier).demander();
      await _ouvrirFacture(premierEssai.resume!.vente);
      return;
    }
    if (!premierEssai.exigeAccord) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(premierEssai.erreur ?? "La vente n'a pas pu être enregistrée.")),
      );
      return;
    }

    // l'accord du gerant vaut pour toutes les regles de cette vente (prix, stock, credit)
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => FeuilleDApprobationDeRemise(
        surValidation: (approbateurId, pin) async {
          final approbation = await ref.read(fournisseurReauthentifierActionSensible).executer(
            approbateurId: approbateurId,
            pin: pin,
            action: ActionSensible.accorderRemiseLibre,
          );
          final erreurPin = approbation.erreurOuNull;
          if (erreurPin != null) {
            if (erreurPin.code == "approbation_refusee") {
              return "Seul un gérant peut approuver cette vente.";
            }
            return MessagesDeConnexion.pourErreur(
              erreurPin,
              maintenant: ref.read(fournisseurHorloge).maintenant(),
            );
          }
          final essaiApprouve = await tenter(approbateurId: approbateurId);
          if (essaiApprouve.resume != null) {
            controleur.viderLePanier();
            ref.read(fournisseurDemandesDeSynchro.notifier).demander();
            return null;
          }
          return essaiApprouve.erreur ?? "La vente n'a pas pu être enregistrée.";
        },
      ),
    );
  }

  // un gerant peut vendre au-dela du stock, mais confirme explicitement
  Future<bool> _confirmerSiDepassement() async {
    final lignes = ref.read(fournisseurControleurDeCaisse).panier.lignes;
    final depotStock = ref.read(fournisseurDepotDeStock);
    final aujourdhui = ref.read(fournisseurHorloge).aujourdhui();
    final depasses = <String>[];
    for (final ligne in lignes) {
      final lots = await depotStock.lotsDisponibles(ligne.declinaisonId);
      var disponible = 0;
      for (final lot in lots) {
        if (!lot.lot.estExpire(aujourdhui) && lot.stock.estPositive) {
          disponible += lot.stock.unites;
        }
      }
      if (ligne.quantite.unites > disponible) {
        depasses.add(ligne.libelle);
      }
    }
    if (depasses.isEmpty || !mounted) {
      return true;
    }
    final reponse = await showDialog<bool>(
      context: context,
      builder: (dialogue) => AlertDialog(
        title: const Text("Stock insuffisant"),
        content: Text(
          "Ces articles dépassent le stock disponible : ${depasses.join(", ")}. "
          "Vendre quand même ?",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogue).pop(false),
            child: const Text("Annuler"),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogue).pop(true),
            child: const Text("Vendre quand même"),
          ),
        ],
      ),
    );
    return reponse ?? false;
  }

  String _texteDuTotal(String? total) {
    return total ?? "—";
  }
}
