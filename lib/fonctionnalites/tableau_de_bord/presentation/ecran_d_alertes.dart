import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/catalogue/presentation/formatage_de_stock.dart";
import "package:go_mystock/fonctionnalites/tableau_de_bord/domaine/entites/tableau_de_bord.dart";
import "package:go_mystock/fonctionnalites/tableau_de_bord/presentation/controleur_d_accueil.dart";
import "package:go_mystock/fonctionnalites/tableau_de_bord/presentation/libelles_de_taches.dart";
import "package:go_mystock/noyau/composants/bandeau_erreur.dart";
import "package:go_mystock/noyau/composants/etat_vide.dart";
import "package:go_mystock/noyau/composants/icone_go_mystock.dart";
import "package:go_mystock/noyau/composants/nom_icone.dart";
import "package:go_mystock/noyau/composants/pastille_statut.dart";
import "package:go_mystock/noyau/composants/squelette.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/navigation/destination_courante.dart";
import "package:go_mystock/noyau/navigation/destination_principale.dart";
import "package:go_mystock/noyau/theme/classe_de_largeur.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";

// les memes taches que l'accueil, avec le nom de chaque produit concerne
class EcranDAlertes extends ConsumerStatefulWidget {
  const EcranDAlertes({super.key});

  @override
  ConsumerState<EcranDAlertes> createState() => _EtatEcranDAlertes();
}

class _EtatEcranDAlertes extends ConsumerState<EcranDAlertes> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(fournisseurControleurDAccueil.notifier).charger());
  }

  void _ouvrirLeStock() {
    ref.read(fournisseurDestination.notifier).choisir(DestinationPrincipale.stock);
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(fournisseurSession);
    if (session == null) {
      return const EtatVide(
        icone: NomIcone.cadenas,
        titre: "Connexion requise",
        message: "Connectez-vous pour voir les alertes.",
      );
    }
    final etat = ref.watch(fournisseurControleurDAccueil);
    final marge = ClasseDeLargeur.depuisLargeur(MediaQuery.sizeOf(context).width).margeEcran;
    final message = etat.messageDErreur;
    final tableau = etat.tableau;

    if (etat.estEnChargement) {
      return ListView(
        padding: EdgeInsets.all(marge),
        children: const [
          Squelette(hauteur: 96),
          SizedBox(height: ESPACE_12),
          Squelette(hauteur: 96),
        ],
      );
    }
    if (message != null || tableau == null) {
      return Padding(
        padding: EdgeInsets.all(marge),
        child: BandeauErreur(message: message ?? "Impossible de lire les alertes."),
      );
    }
    if (tableau.estVide) {
      return const EtatVide(
        icone: NomIcone.succes,
        titre: "Rien à signaler",
        message: "Aucun produit en rupture, périmé ou bientôt périmé.",
      );
    }
    return ListView.separated(
      padding: EdgeInsets.all(marge),
      itemCount: tableau.taches.length,
      separatorBuilder: (_, _) => const SizedBox(height: ESPACE_12),
      itemBuilder: (_, index) {
        return _SectionDAlerte(
          tache: tableau.taches[index],
          tableau: tableau,
          surClic: _ouvrirLeStock,
        );
      },
    );
  }
}

class _SectionDAlerte extends StatelessWidget {
  const _SectionDAlerte({required this.tache, required this.tableau, required this.surClic});

  final TacheDuJour tache;
  final TableauDeBord tableau;
  final VoidCallback surClic;

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    final perte = tache.perteEstimee;
    return Container(
      padding: const EdgeInsets.all(ESPACE_12),
      decoration: BoxDecoration(
        color: jetons.surface,
        borderRadius: BorderRadius.circular(RAYON_CARTE),
        border: Border.all(color: jetons.bordure),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconeGoMyStock(LibellesDeTaches.icone(tache.type), couleur: jetons.texteDoux),
              const SizedBox(width: ESPACE_8),
              Expanded(
                child: Text(
                  LibellesDeTaches.titre(tache.type, tache.nombre),
                  style: JetonsTypographie.titre3.copyWith(color: jetons.texte),
                ),
              ),
            ],
          ),
          const SizedBox(height: ESPACE_8),
          Align(
            alignment: Alignment.centerLeft,
            child: PastilleStatut(
              texte: LibellesDeTaches.urgence(tache.type),
              type: LibellesDeTaches.gravite(tache.type),
            ),
          ),
          const SizedBox(height: ESPACE_8),
          if (tache.lots.isNotEmpty)
            for (final alerte in tache.lots)
              InkWell(
                onTap: surClic,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: CIBLE_MINIMUM),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: ESPACE_4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          alerte.produit,
                          style: JetonsTypographie.corps.copyWith(color: jetons.texte),
                        ),
                        Text(
                          "Lot ${alerte.numeroDeLot} · "
                          "Reste ${FormatageDeStock.quantite(alerte.reste, alerte.unite)} · "
                          "Expire le ${alerte.datePeremption.formaterFrancais()}",
                          style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
                        ),
                      ],
                    ),
                  ),
                ),
              )
          else
            for (final declinaisonId in tache.declinaisonIds)
              InkWell(
                onTap: surClic,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: CIBLE_MINIMUM),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      tableau.libelleDe(declinaisonId),
                      style: JetonsTypographie.corps.copyWith(color: jetons.texte),
                    ),
                  ),
                ),
              ),
          if (perte != null) ...[
            const SizedBox(height: ESPACE_8),
            Text(
              "Valeur d'achat concernée : ${perte.formater()}",
              style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
            ),
          ],
        ],
      ),
    );
  }
}
