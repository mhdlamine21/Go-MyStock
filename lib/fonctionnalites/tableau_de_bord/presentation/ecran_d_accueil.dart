import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/tableau_de_bord/domaine/entites/tableau_de_bord.dart";
import "package:go_mystock/fonctionnalites/tableau_de_bord/presentation/controleur_d_accueil.dart";
import "package:go_mystock/fonctionnalites/tableau_de_bord/presentation/etat_d_accueil.dart";
import "package:go_mystock/fonctionnalites/tableau_de_bord/presentation/libelles_de_taches.dart";
import "package:go_mystock/fonctionnalites/ventes/presentation/carte_du_recap.dart";
import "package:go_mystock/noyau/composants/bandeau_erreur.dart";
import "package:go_mystock/noyau/composants/etat_vide.dart";
import "package:go_mystock/noyau/composants/icone_go_mystock.dart";
import "package:go_mystock/noyau/composants/indicateur_synchro.dart";
import "package:go_mystock/noyau/composants/nom_icone.dart";
import "package:go_mystock/noyau/composants/pastille_statut.dart";
import "package:go_mystock/noyau/composants/squelette.dart";
import "package:go_mystock/noyau/composants/tuile_kpi.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/navigation/destination_courante.dart";
import "package:go_mystock/noyau/navigation/destination_principale.dart";
import "package:go_mystock/noyau/theme/classe_de_largeur.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";

// « quoi faire aujourd'hui » : les chiffres du jour puis les taches, la plus urgente en premier
class EcranDAccueil extends ConsumerStatefulWidget {
  const EcranDAccueil({super.key});

  @override
  ConsumerState<EcranDAccueil> createState() => _EtatEcranDAccueil();
}

class _EtatEcranDAccueil extends ConsumerState<EcranDAccueil> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(fournisseurControleurDAccueil.notifier).charger());
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(fournisseurSession);
    if (session == null) {
      return const EtatVide(
        icone: NomIcone.cadenas,
        titre: "Connexion requise",
        message: "Connectez-vous pour voir votre journée.",
      );
    }
    final etat = ref.watch(fournisseurControleurDAccueil);
    final jetons = context.jetons;
    return LayoutBuilder(
      builder: (context, contraintes) {
        final classe = ClasseDeLargeur.depuisLargeur(contraintes.maxWidth);
        return RefreshIndicator(
          onRefresh: ref.read(fournisseurControleurDAccueil.notifier).charger,
          child: ListView(
            padding: EdgeInsets.all(classe.margeEcran),
            children: [
              Text(
                "Bonjour, ${session.nomAffiche}",
                style: JetonsTypographie.titre1.copyWith(color: jetons.texte),
              ),
              const SizedBox(height: ESPACE_8),
              Align(
                alignment: Alignment.centerLeft,
                child: IndicateurSynchro(etat: etat.etatDeSynchro, estEnLigne: etat.estEnLigne),
              ),
              const SizedBox(height: ESPACE_16),
              ..._corps(etat, classe),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _corps(EtatDAccueil etat, ClasseDeLargeur classe) {
    final message = etat.messageDErreur;
    if (message != null) {
      return [BandeauErreur(message: message, libelleAction: "Réessayer", surAction: _recharger)];
    }
    final tableau = etat.tableau;
    if (etat.estEnChargement || tableau == null) {
      return const [
        Squelette(hauteur: 96, rayon: RAYON_TUILE),
        SizedBox(height: ESPACE_12),
        Squelette(hauteur: 96, rayon: RAYON_TUILE),
        SizedBox(height: ESPACE_12),
        Squelette(hauteur: 72, rayon: RAYON_CARTE),
      ];
    }
    return [
      _grilleDeKpi(tableau.indicateurs, classe),
      const CarteDuRecap(),
      const SizedBox(height: ESPACE_16),
      ..._perteExposee(tableau),
      _titreDeSection("À faire aujourd'hui"),
      ..._taches(tableau),
    ];
  }

  void _recharger() {
    ref.read(fournisseurControleurDAccueil.notifier).charger();
  }

  Widget _titreDeSection(String titre) {
    final jetons = context.jetons;
    return Padding(
      padding: const EdgeInsets.only(bottom: ESPACE_8),
      child: Text(titre, style: JetonsTypographie.titre2.copyWith(color: jetons.texte)),
    );
  }

  Widget _grilleDeKpi(IndicateursDuJour indicateurs, ClasseDeLargeur classe) {
    final tuiles = [
      TuileKpi(
        libelle: "Ventes du jour",
        valeur: indicateurs.ventesDuJour.formater(),
        icone: NomIcone.vente,
      ),
      TuileKpi(
        libelle: "Nombre de ventes",
        valeur: "${indicateurs.nombreDeVentes}",
        icone: NomIcone.recu,
      ),
      TuileKpi(
        libelle: "Produits en stock",
        valeur: "${indicateurs.nombreDeProduitsEnStock}",
        icone: NomIcone.produits,
      ),
      TuileKpi(
        libelle: "Alertes",
        valeur: "${indicateurs.nombreDAlertes}",
        icone: NomIcone.alertes,
      ),
    ];
    final colonnes = _colonnesDeKpi(classe);
    return LayoutBuilder(
      builder: (context, contraintes) {
        final largeurDeTuile = (contraintes.maxWidth - ESPACE_12 * (colonnes - 1)) / colonnes;
        return Wrap(
          spacing: ESPACE_12,
          runSpacing: ESPACE_12,
          children: [
            for (final tuile in tuiles) SizedBox(width: largeurDeTuile, child: tuile),
          ],
        );
      },
    );
  }

  // quatre indicateurs : une colonne sur 280 dp, deux sur smartphone, quatre sur tablette
  int _colonnesDeKpi(ClasseDeLargeur classe) {
    switch (classe) {
      case ClasseDeLargeur.tresCompact:
        return 1;
      case ClasseDeLargeur.compact:
      case ClasseDeLargeur.moyen:
        return 2;
      case ClasseDeLargeur.etendu:
        return 4;
    }
  }

  List<Widget> _perteExposee(TableauDeBord tableau) {
    final perte = tableau.perteExposee;
    if (perte == null || !perte.estPositif) {
      return const [];
    }
    final jetons = context.jetons;
    var precision = "";
    if (tableau.coutsIncomplets) {
      precision = " au moins";
    }
    return [
      Container(
        padding: const EdgeInsets.all(ESPACE_16),
        decoration: BoxDecoration(
          color: jetons.avertissementDoux,
          borderRadius: BorderRadius.circular(RAYON_CARTE),
        ),
        child: Row(
          children: [
            IconeGoMyStock(NomIcone.perte, couleur: jetons.avertissement),
            const SizedBox(width: ESPACE_12),
            Expanded(
              child: Text(
                "Risque de perte :$precision ${perte.formater()} de marchandise expirée "
                "ou qui expire d'ici 30 jours.",
                style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texte),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: ESPACE_16),
    ];
  }

  List<Widget> _taches(TableauDeBord tableau) {
    final jetons = context.jetons;
    if (tableau.estVide) {
      return [
        Container(
          padding: const EdgeInsets.all(ESPACE_16),
          decoration: BoxDecoration(
            color: jetons.succesDoux,
            borderRadius: BorderRadius.circular(RAYON_CARTE),
          ),
          child: Row(
            children: [
              IconeGoMyStock(NomIcone.succes, couleur: jetons.succes),
              const SizedBox(width: ESPACE_12),
              Expanded(
                child: Text(
                  "Rien d'urgent aujourd'hui. Bonne vente !",
                  style: JetonsTypographie.titre3.copyWith(color: jetons.texte),
                ),
              ),
            ],
          ),
        ),
      ];
    }
    return [
      for (final tache in tableau.taches)
        Padding(
          padding: const EdgeInsets.only(bottom: ESPACE_8),
          child: _CarteDeTache(tache: tache, surClic: _ouvrirLeStock),
        ),
    ];
  }

  void _ouvrirLeStock() {
    ref.read(fournisseurDestination.notifier).choisir(DestinationPrincipale.stock);
  }
}

class _CarteDeTache extends StatelessWidget {
  const _CarteDeTache({required this.tache, required this.surClic});

  final TacheDuJour tache;
  final VoidCallback surClic;

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    final perte = tache.perteEstimee;
    final titre = LibellesDeTaches.titre(tache.type, tache.nombre);
    var detail = "";
    if (perte != null && perte.estPositif) {
      detail = "Valeur d'achat : ${perte.formater()}";
    }
    return Semantics(
      button: true,
      label: titre,
      excludeSemantics: true,
      child: InkWell(
        onTap: surClic,
        borderRadius: BorderRadius.circular(RAYON_CARTE),
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.all(ESPACE_12),
          decoration: BoxDecoration(
            color: jetons.surface,
            borderRadius: BorderRadius.circular(RAYON_CARTE),
            border: Border.all(color: jetons.bordure),
          ),
          child: Row(
            children: [
              IconeGoMyStock(LibellesDeTaches.icone(tache.type), couleur: _couleur(jetons)),
              const SizedBox(width: ESPACE_12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(titre, style: JetonsTypographie.titre3.copyWith(color: jetons.texte)),
                    if (detail.isNotEmpty)
                      Text(
                        detail,
                        style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
                      ),
                  ],
                ),
              ),
              IconeGoMyStock(NomIcone.chevronDroite, couleur: jetons.texteDoux),
            ],
          ),
        ),
      ),
    );
  }

  Color _couleur(JetonsCouleurs jetons) {
    switch (LibellesDeTaches.gravite(tache.type)) {
      case TypeDePastille.erreur:
        return jetons.erreur;
      case TypeDePastille.avertissement:
        return jetons.avertissement;
      case TypeDePastille.info:
        return jetons.info;
      case TypeDePastille.succes:
        return jetons.succes;
      case TypeDePastille.neutre:
        return jetons.texteDoux;
    }
  }
}
