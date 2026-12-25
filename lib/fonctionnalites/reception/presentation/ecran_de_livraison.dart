import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/ligne_de_stock_produit.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/saisies_de_catalogue.dart";
import "package:go_mystock/fonctionnalites/reception/presentation/controleur_de_livraison.dart";
import "package:go_mystock/fonctionnalites/reception/presentation/etat_de_livraison.dart";
import "package:go_mystock/fonctionnalites/reception/presentation/feuille_de_choix_de_produit.dart";
import "package:go_mystock/fonctionnalites/reception/presentation/feuille_de_ligne_de_livraison.dart";
import "package:go_mystock/noyau/composants/bandeau_erreur.dart";
import "package:go_mystock/noyau/composants/bouton_principal.dart";
import "package:go_mystock/noyau/composants/icone_go_mystock.dart";
import "package:go_mystock/noyau/composants/nom_icone.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";

// un bon de livraison : plusieurs produits recus d'un meme fournisseur, valides en une fois
class EcranDeLivraison extends ConsumerStatefulWidget {
  const EcranDeLivraison({super.key});

  @override
  ConsumerState<EcranDeLivraison> createState() => _EtatEcranDeLivraison();
}

class _EtatEcranDeLivraison extends ConsumerState<EcranDeLivraison> {
  final TextEditingController _fournisseur = TextEditingController();

  @override
  void initState() {
    super.initState();
    // un bon abandonne a moitie ne doit pas reapparaitre a la visite suivante
    Future.microtask(() => ref.read(fournisseurControleurDeLivraison.notifier).recommencer());
  }

  @override
  void dispose() {
    _fournisseur.dispose();
    super.dispose();
  }

  Future<void> _ajouterUnProduit() async {
    final produit = await showModalBottomSheet<LigneDeStockProduit>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const FeuilleDeChoixDeProduit(),
    );
    if (produit == null || !mounted) {
      return;
    }
    final ligne = await _saisirUneLigne(produit, null);
    if (ligne == null) {
      return;
    }
    ref.read(fournisseurControleurDeLivraison.notifier).ajouterUneLigne(ligne);
  }

  Future<void> _corrigerUneLigne(int position, LigneDeLivraison ligne) async {
    final corrigee = await _saisirUneLigne(ligne.produit, ligne);
    if (corrigee == null) {
      return;
    }
    ref.read(fournisseurControleurDeLivraison.notifier).remplacerUneLigne(position, corrigee);
  }

  Future<LigneDeLivraison?> _saisirUneLigne(LigneDeStockProduit produit, LigneDeLivraison? ligne) {
    return showModalBottomSheet<LigneDeLivraison>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => FeuilleDeLigneDeLivraison(produit: produit, ligne: ligne),
    );
  }

  Future<void> _valider() async {
    final estEnregistree = await ref.read(fournisseurControleurDeLivraison.notifier).valider();
    if (!estEnregistree || !mounted) {
      return;
    }
    _fournisseur.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Bon de livraison enregistré")),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    final etat = ref.watch(fournisseurControleurDeLivraison);
    final controleur = ref.read(fournisseurControleurDeLivraison.notifier);
    final erreur = etat.messageDErreur;
    return Scaffold(
      appBar: AppBar(title: const Text("Bon de livraison")),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.all(ESPACE_16),
              children: [
                TextField(
                  controller: _fournisseur,
                  onChanged: controleur.definirLeFournisseur,
                  decoration: const InputDecoration(labelText: "Fournisseur (facultatif)"),
                ),
                const SizedBox(height: ESPACE_16),
                if (etat.estVide)
                  Text(
                    "Ajoutez chaque produit livré, avec sa quantité et son prix d'achat.",
                    style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
                  ),
                for (var indice = 0; indice < etat.lignes.length; indice++) ...[
                  _TuileDeLigne(
                    ligne: etat.lignes[indice],
                    surCorrection: () => _corrigerUneLigne(indice, etat.lignes[indice]),
                    surRetrait: () => controleur.retirerUneLigne(indice),
                  ),
                  const SizedBox(height: ESPACE_8),
                ],
                const SizedBox(height: ESPACE_8),
                OutlinedButton(
                  onPressed: _ajouterUnProduit,
                  child: const Text("Ajouter un produit"),
                ),
                if (!etat.estVide) ...[
                  const SizedBox(height: ESPACE_16),
                  Text(
                    "Valeur d'achat : ${etat.valeurTotale.formater()}",
                    style: JetonsTypographie.titre3.copyWith(color: jetons.texte),
                  ),
                ],
                if (erreur != null) ...[
                  const SizedBox(height: ESPACE_12),
                  BandeauErreur(message: erreur),
                ],
                const SizedBox(height: ESPACE_16),
                BoutonPrincipal(
                  libelle: "Enregistrer le bon de livraison",
                  estEnChargement: etat.estEnEnvoi,
                  auClic: _valider,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TuileDeLigne extends StatelessWidget {
  const _TuileDeLigne({
    required this.ligne,
    required this.surCorrection,
    required this.surRetrait,
  });

  final LigneDeLivraison ligne;
  final VoidCallback surCorrection;
  final VoidCallback surRetrait;

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    final quantite = SaisiesDeCatalogue.texteDeQuantite(ligne.quantite.unites, ligne.produit.unite);
    return InkWell(
      onTap: surCorrection,
      borderRadius: BorderRadius.circular(RAYON_CARTE),
      child: Container(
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
                    ligne.produit.libelle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: JetonsTypographie.titre3.copyWith(color: jetons.texte),
                  ),
                  Text(
                    "$quantite reçu(s) · ${ligne.valeur.formater()}",
                    style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: "Retirer la ligne",
              onPressed: surRetrait,
              icon: IconeGoMyStock(NomIcone.fermer, couleur: jetons.texteDoux),
            ),
          ],
        ),
      ),
    );
  }
}
