import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/article_de_caisse.dart";
import "package:go_mystock/fonctionnalites/scan/presentation/bouton_de_scan.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/ligne_de_panier.dart";
import "package:go_mystock/fonctionnalites/ventes/presentation/composants_de_caisse.dart";
import "package:go_mystock/fonctionnalites/ventes/presentation/controleur_de_caisse.dart";
import "package:go_mystock/fonctionnalites/ventes/presentation/etat_de_caisse.dart";
import "package:go_mystock/fonctionnalites/ventes/presentation/feuille_d_approbation_de_remise.dart";
import "package:go_mystock/fonctionnalites/ventes/presentation/feuille_de_remise.dart";
import "package:go_mystock/noyau/composants/bandeau_erreur.dart";
import "package:go_mystock/noyau/composants/bouton_principal.dart";
import "package:go_mystock/noyau/composants/etat_vide.dart";
import "package:go_mystock/noyau/composants/icone_go_mystock.dart";
import "package:go_mystock/noyau/composants/nom_icone.dart";
import "package:go_mystock/noyau/composants/pastille_statut.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/theme/classe_de_largeur.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";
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
        return _confirmation(vente.vente.total.formater(), vente.aDesAnomalies);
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
      surChangement: (quantite) => controleur.changerQuantite(ligne.declinaisonId, quantite),
      surSuppression: () => controleur.retirer(ligne.declinaisonId),
      surPrix: (prix) => controleur.changerPrix(ligne.declinaisonId, prix),
    );
  }

  // une ligne au poids avance de 100 g, une ligne en pieces d'une piece
  Quantite _pasPourLigne(LigneDePanier ligne) {
    if (ligne.diviseurDePrix == 1) {
      return const Quantite(1);
    }
    return const Quantite(100);
  }

  Widget _confirmation(String total, bool aDesAnomalies) {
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
          Text(total, style: JetonsTypographie.chiffreKpi.copyWith(color: jetons.texte)),
          if (aDesAnomalies) ...[
            const SizedBox(height: ESPACE_12),
            const PastilleStatut(
              texte: "Stock insuffisant, le gérant sera prévenu",
              type: TypeDePastille.avertissement,
            ),
          ],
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
          _ligneDeRemise(etat, controleur),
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

  Widget _ligneDeRemise(EtatDeCaisse etat, ControleurDeCaisse controleur) {
    final jetons = context.jetons;
    final totaux = etat.panier.totaux.valeurOuNull;
    final remise = etat.panier.remise;
    var libelle = "Ajouter une remise";
    if (remise != null && totaux != null) {
      libelle = "Remise : -${totaux.remiseMontant.formater()}";
    }
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        onPressed: () => _ouvrirLaRemise(etat, controleur),
        icon: IconeGoMyStock(NomIcone.remise, taille: 20, couleur: jetons.primaire),
        label: Text(libelle),
      ),
    );
  }

  Future<void> _ouvrirLaRemise(EtatDeCaisse etat, ControleurDeCaisse controleur) async {
    final totaux = etat.panier.totaux.valeurOuNull;
    if (totaux == null) {
      return;
    }
    final choix = await showModalBottomSheet<ChoixDeRemise>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) {
        return FeuilleDeRemise(sousTotal: totaux.sousTotal, remiseActuelle: etat.panier.remise);
      },
    );
    if (choix == null) {
      return;
    }
    controleur.appliquerRemise(choix.remise);
  }

  Future<void> _encaisser(ControleurDeCaisse controleur) async {
    final doitApprouver = await controleur.encaisser();
    if (!doitApprouver || !mounted) {
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const FeuilleDApprobationDeRemise(),
    );
  }

  String _texteDuTotal(String? total) {
    return total ?? "—";
  }
}
