import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/ligne_de_stock_produit.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/controleur_de_stock.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/ecran_des_archives.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/etat_de_stock.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/feuille_d_actions_de_produit.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/feuille_d_inventaire.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/feuille_de_perte.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/feuille_de_reception.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/formatage_de_stock.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/formulaire_de_produit.dart";
import "package:go_mystock/noyau/composants/bandeau_erreur.dart";
import "package:go_mystock/noyau/composants/etat_vide.dart";
import "package:go_mystock/noyau/composants/icone_go_mystock.dart";
import "package:go_mystock/noyau/composants/nom_icone.dart";
import "package:go_mystock/fonctionnalites/scan/presentation/bouton_de_scan.dart";
import "package:go_mystock/noyau/composants/pastille_statut.dart";
import "package:go_mystock/noyau/composants/squelette.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/securite/politique_de_permissions.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/theme/classe_de_largeur.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";

class EcranDeStock extends ConsumerStatefulWidget {
  const EcranDeStock({super.key});

  @override
  ConsumerState<EcranDeStock> createState() => _EtatEcranDeStock();
}

class _EtatEcranDeStock extends ConsumerState<EcranDeStock> {
  final TextEditingController _recherche = TextEditingController();

  @override
  void dispose() {
    _recherche.dispose();
    super.dispose();
  }

  // un code scanne remplit la recherche : le produit correspondant remonte seul
  void _chercherLeCode(String code) {
    _recherche.text = code;
    ref.read(fournisseurControleurDeStock.notifier).rechercher(code);
  }

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(fournisseurControleurDeStock.notifier).charger());
  }

  Future<void> _ouvrirLeFormulaire() async {
    final nouvelleDeclinaisonId = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(builder: (_) => const FormulaireDeProduit()),
    );
    if (nouvelleDeclinaisonId == null || !mounted) {
      return;
    }
    final session = ref.read(fournisseurSession);
    if (session == null ||
        !PolitiqueDePermissions.autorise(session.role, Permission.receptionner)) {
      return;
    }
    LigneDeStockProduit? produit;
    for (final ligne in ref.read(fournisseurControleurDeStock).lignes) {
      if (ligne.declinaisonId == nouvelleDeclinaisonId) {
        produit = ligne;
        break;
      }
    }
    if (produit == null || !mounted) {
      return;
    }
    final veutReceptionner = await showDialog<bool>(
      context: context,
      builder: (dialogue) => AlertDialog(
        title: const Text("Réceptionner une quantité maintenant ?"),
        content: Text("Voulez-vous ajouter du stock pour « ${produit!.libelle} » ?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogue).pop(false),
            child: const Text("Non"),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogue).pop(true),
            child: const Text("Oui"),
          ),
        ],
      ),
    );
    if (veutReceptionner == true && mounted) {
      _ouvrirUneFeuille(FeuilleDeReception(produit: produit));
    }
  }

  void _ouvrirLesArchives() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const EcranDesArchives()),
    );
  }

  void _ouvrirUneFeuille(Widget feuille) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => feuille,
    );
  }

  Future<void> _ouvrirLaModification(LigneDeStockProduit produit) async {
    final fiche = await ref
        .read(fournisseurControleurDeStock.notifier)
        .ficheDuProduit(produit.declinaisonId);
    if (fiche == null || !mounted) {
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => FormulaireDeProduit(fiche: fiche)),
    );
  }

  void _ouvrirLesActions(
    LigneDeStockProduit produit, {
    required bool peutReceptionner,
    required bool peutDeclarerPerte,
    required bool peutCompter,
    required bool peutModifier,
  }) {
    VoidCallback? reception;
    VoidCallback? perte;
    VoidCallback? inventaire;
    VoidCallback? modification;
    if (peutReceptionner) {
      reception = () => _ouvrirUneFeuille(FeuilleDeReception(produit: produit));
    }
    if (peutDeclarerPerte) {
      perte = () => _ouvrirUneFeuille(FeuilleDePerte(produit: produit));
    }
    if (peutCompter) {
      inventaire = () => _ouvrirUneFeuille(FeuilleDInventaire(produit: produit));
    }
    if (peutModifier) {
      modification = () => _ouvrirLaModification(produit);
    }
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => FeuilleDActionsDeProduit(
        produit: produit,
        surReception: reception,
        surPerte: perte,
        surInventaire: inventaire,
        surModification: modification,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(fournisseurSession);
    if (session == null) {
      return const EtatVide(
        icone: NomIcone.cadenas,
        titre: "Connexion requise",
        message: "Connectez-vous pour voir le stock.",
      );
    }
    ref.listen<EtatDeStock>(fournisseurControleurDeStock, (_, nouveau) {
      final succes = nouveau.messageDeSucces;
      if (succes != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(succes)));
        ref.read(fournisseurControleurDeStock.notifier).effacerMessages();
      }
    });
    final etat = ref.watch(fournisseurControleurDeStock);
    final controleur = ref.read(fournisseurControleurDeStock.notifier);
    final peutCreer = PolitiqueDePermissions.autorise(
      session.role,
      Permission.creerOuModifierProduit,
    );
    final droits = _DroitsDeStock(
      peutCreer: peutCreer,
      peutReceptionner: PolitiqueDePermissions.autorise(session.role, Permission.receptionner),
      peutDeclarerPerte: PolitiqueDePermissions.autorise(session.role, Permission.declarerPerte),
      peutCompter: PolitiqueDePermissions.autorise(session.role, Permission.lancerInventaire),
    );
    final largeur = MediaQuery.sizeOf(context).width;
    final marge = ClasseDeLargeur.depuisLargeur(largeur).margeEcran;
    return Padding(
      padding: EdgeInsets.all(marge),
      child: Column(
        children: [
          _entete(controleur, peutCreer),
          const SizedBox(height: ESPACE_12),
          if (etat.messageDErreur != null) ...[
            BandeauErreur(message: etat.messageDErreur!),
            const SizedBox(height: ESPACE_8),
          ],
          Expanded(child: _liste(etat, droits)),
        ],
      ),
    );
  }

  Widget _entete(ControleurDeStock controleur, bool peutCreer) {
    final jetons = context.jetons;
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _recherche,
            onChanged: controleur.rechercher,
            decoration: InputDecoration(
              hintText: "Chercher un produit ou un code-barres",
              suffixIcon: BoutonDeScan(surCode: _chercherLeCode),
              prefixIcon: Padding(
                padding: const EdgeInsets.all(ESPACE_12),
                child: IconeGoMyStock(NomIcone.recherche, couleur: jetons.texteDoux),
              ),
            ),
          ),
        ),
        if (peutCreer) ...[
          const SizedBox(width: ESPACE_8),
          IconButton.outlined(
            tooltip: "Produits archivés",
            onPressed: _ouvrirLesArchives,
            icon: IconeGoMyStock(NomIcone.lots, couleur: jetons.texteDoux),
          ),
          const SizedBox(width: ESPACE_8),
          IconButton.filled(
            tooltip: "Nouveau produit",
            onPressed: _ouvrirLeFormulaire,
            icon: IconeGoMyStock(NomIcone.ajouter, couleur: jetons.surPrimaire),
          ),
        ],
      ],
    );
  }

  Widget _liste(EtatDeStock etat, _DroitsDeStock droits) {
    if (etat.estEnChargement) {
      return ListView(
        children: const [
          Squelette(hauteur: 72, rayon: RAYON_CARTE),
          SizedBox(height: ESPACE_8),
          Squelette(hauteur: 72, rayon: RAYON_CARTE),
          SizedBox(height: ESPACE_8),
          Squelette(hauteur: 72, rayon: RAYON_CARTE),
        ],
      );
    }
    if (etat.lignes.isEmpty) {
      return _videSelonLeContexte(etat, droits.peutCreer);
    }
    return ListView.separated(
      itemCount: etat.lignes.length,
      separatorBuilder: (_, _) => const SizedBox(height: ESPACE_8),
      itemBuilder: (context, indice) {
        final produit = etat.lignes[indice];
        return _TuileDeStock(
          produit: produit,
          auClic: _actionDeLaTuile(produit, droits),
          surInventaire: _actionInventaire(produit, droits),
        );
      },
    );
  }

  VoidCallback? _actionInventaire(LigneDeStockProduit produit, _DroitsDeStock droits) {
    if (!produit.estEnAnomalie || !droits.peutCompter) {
      return null;
    }
    return () => _ouvrirUneFeuille(FeuilleDInventaire(produit: produit));
  }

  VoidCallback? _actionDeLaTuile(LigneDeStockProduit produit, _DroitsDeStock droits) {
    if (!droits.aUneAction) {
      return null;
    }
    return () => _ouvrirLesActions(
      produit,
      peutReceptionner: droits.peutReceptionner,
      peutDeclarerPerte: droits.peutDeclarerPerte,
      peutCompter: droits.peutCompter,
      peutModifier: droits.peutCreer,
    );
  }

  Widget _videSelonLeContexte(EtatDeStock etat, bool peutCreer) {
    if (etat.texteRecherche.trim().isNotEmpty) {
      return const EtatVide(
        icone: NomIcone.recherche,
        titre: "Aucun produit trouvé",
        message: "Vérifiez l'orthographe ou le code-barres.",
      );
    }
    if (peutCreer) {
      return EtatVide(
        icone: NomIcone.produits,
        titre: "Aucun produit",
        message: "Ajoutez votre premier produit pour commencer à vendre.",
        libelleAction: "Ajouter un produit",
        surAction: _ouvrirLeFormulaire,
      );
    }
    return const EtatVide(
      icone: NomIcone.produits,
      titre: "Aucun produit",
      message: "Le gérant ou le magasinier doit d'abord ajouter des produits.",
    );
  }
}

class _DroitsDeStock {
  const _DroitsDeStock({
    required this.peutCreer,
    required this.peutReceptionner,
    required this.peutDeclarerPerte,
    required this.peutCompter,
  });

  final bool peutCreer;
  final bool peutReceptionner;
  final bool peutDeclarerPerte;
  final bool peutCompter;

  bool get aUneAction => peutReceptionner || peutDeclarerPerte || peutCompter || peutCreer;
}

class _TuileDeStock extends StatelessWidget {
  const _TuileDeStock({
    required this.produit,
    required this.auClic,
    this.surInventaire,
  });

  final LigneDeStockProduit produit;
  final VoidCallback? auClic;
  final VoidCallback? surInventaire;

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    final stock = FormatageDeStock.quantite(produit.stock, produit.unite);
    return Semantics(
      container: true,
      label: "${produit.libelle}, ${produit.prixDeVente.formater()}, stock $stock",
      excludeSemantics: true,
      child: InkWell(
        onTap: auClic,
        borderRadius: BorderRadius.circular(RAYON_CARTE),
        child: Container(
          constraints: const BoxConstraints(minHeight: 72),
          padding: const EdgeInsets.all(ESPACE_12),
          decoration: BoxDecoration(
            color: jetons.surface,
            borderRadius: BorderRadius.circular(RAYON_CARTE),
            border: Border.all(color: jetons.bordure),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      produit.libelle,
                      style: JetonsTypographie.titre3.copyWith(color: jetons.texte),
                    ),
                    const SizedBox(height: ESPACE_4),
                    Text(
                      produit.prixDeVente.formater(),
                      style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: ESPACE_8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    stock,
                    style: JetonsTypographie.titre2.copyWith(color: jetons.texte),
                  ),
                  ..._pastille(),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // jamais la couleur seule : chaque etat porte un texte et une icone
  List<Widget> _pastille() {
    if (produit.estEnAnomalie) {
      return [
        const SizedBox(height: ESPACE_4),
        const PastilleStatut(texte: "À vérifier", type: TypeDePastille.erreur),
        if (surInventaire != null)
          TextButton.icon(
            onPressed: surInventaire,
            icon: const Icon(Icons.fact_check_outlined, size: 18),
            label: const Text("Inventaire"),
          ),
      ];
    }
    if (produit.estEnRupture) {
      return const [
        SizedBox(height: ESPACE_4),
        PastilleStatut(texte: "Rupture", type: TypeDePastille.erreur),
      ];
    }
    if (produit.estSousLeSeuil) {
      return const [
        SizedBox(height: ESPACE_4),
        PastilleStatut(texte: "Stock bas", type: TypeDePastille.avertissement),
      ];
    }
    return const [];
  }
}
