import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/fiche_de_produit.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/controleur_des_archives.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/etat_des_archives.dart";
import "package:go_mystock/noyau/composants/bandeau_erreur.dart";
import "package:go_mystock/noyau/composants/etat_vide.dart";
import "package:go_mystock/noyau/composants/nom_icone.dart";
import "package:go_mystock/noyau/composants/squelette.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";

// produits retires du catalogue : on les retrouve ici pour les remettre en rayon
class EcranDesArchives extends ConsumerStatefulWidget {
  const EcranDesArchives({super.key});

  @override
  ConsumerState<EcranDesArchives> createState() => _EtatEcranDesArchives();
}

class _EtatEcranDesArchives extends ConsumerState<EcranDesArchives> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(fournisseurControleurDesArchives.notifier).charger());
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<EtatDesArchives>(fournisseurControleurDesArchives, (_, nouveau) {
      final succes = nouveau.messageDeSucces;
      if (succes != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(succes)));
        ref.read(fournisseurControleurDesArchives.notifier).effacerMessages();
      }
    });
    final etat = ref.watch(fournisseurControleurDesArchives);
    final controleur = ref.read(fournisseurControleurDesArchives.notifier);
    final erreur = etat.messageDErreur;
    return Scaffold(
      appBar: AppBar(title: const Text("Produits archivés")),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: const EdgeInsets.all(ESPACE_16),
              child: Column(
                children: [
                  if (erreur != null) ...[
                    BandeauErreur(message: erreur),
                    const SizedBox(height: ESPACE_8),
                  ],
                  Expanded(child: _contenu(etat, controleur)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _contenu(EtatDesArchives etat, ControleurDesArchives controleur) {
    if (etat.estEnChargement) {
      return ListView(
        children: const [
          Squelette(hauteur: 72, rayon: RAYON_CARTE),
          SizedBox(height: ESPACE_8),
          Squelette(hauteur: 72, rayon: RAYON_CARTE),
        ],
      );
    }
    if (etat.produits.isEmpty) {
      return const EtatVide(
        icone: NomIcone.produits,
        titre: "Aucun produit archivé",
        message: "Les produits que vous archivez apparaissent ici.",
      );
    }
    return ListView.separated(
      itemCount: etat.produits.length,
      separatorBuilder: (_, _) => const SizedBox(height: ESPACE_8),
      itemBuilder: (context, indice) {
        final produit = etat.produits[indice];
        return _TuileArchivee(
          produit: produit,
          surRestauration: () => controleur.restaurer(produit),
        );
      },
    );
  }
}

class _TuileArchivee extends StatelessWidget {
  const _TuileArchivee({required this.produit, required this.surRestauration});

  final FicheDeProduit produit;
  final VoidCallback surRestauration;

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    return Container(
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
                  produit.nom,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: JetonsTypographie.titre3.copyWith(color: jetons.texte),
                ),
                Text(
                  produit.prixDeVente.formater(),
                  style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
                ),
              ],
            ),
          ),
          const SizedBox(width: ESPACE_8),
          OutlinedButton(onPressed: surRestauration, child: const Text("Restaurer")),
        ],
      ),
    );
  }
}
