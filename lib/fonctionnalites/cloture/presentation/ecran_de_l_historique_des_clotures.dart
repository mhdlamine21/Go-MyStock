import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/cloture/domaine/entites/jour_de_cloture.dart";
import "package:go_mystock/fonctionnalites/cloture/presentation/controleur_de_l_historique_des_clotures.dart";
import "package:go_mystock/fonctionnalites/cloture/presentation/formatage_de_cloture.dart";
import "package:go_mystock/fonctionnalites/rapports/domaine/entites/periode_de_rapport.dart";
import "package:go_mystock/fonctionnalites/rapports/presentation/libelles_de_rapports.dart";
import "package:go_mystock/fonctionnalites/ventes/presentation/formatage_d_historique.dart";
import "package:go_mystock/noyau/composants/bandeau_erreur.dart";
import "package:go_mystock/noyau/composants/etat_vide.dart";
import "package:go_mystock/noyau/composants/nom_icone.dart";
import "package:go_mystock/noyau/composants/squelette.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/theme/classe_de_largeur.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";

// une ligne par jour : l'ecart, qui a cloture et si la cloture a ete refaite
class EcranDeLHistoriqueDesClotures extends ConsumerStatefulWidget {
  const EcranDeLHistoriqueDesClotures({super.key});

  @override
  ConsumerState<EcranDeLHistoriqueDesClotures> createState() => _EtatEcranDeLHistorique();
}

class _EtatEcranDeLHistorique extends ConsumerState<EcranDeLHistoriqueDesClotures> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(fournisseurControleurDeLHistoriqueDesClotures.notifier).charger(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(fournisseurSession);
    if (session == null) {
      return const Scaffold(
        body: EtatVide(
          icone: NomIcone.cadenas,
          titre: "Connexion requise",
          message: "Connectez-vous pour voir les clôtures.",
        ),
      );
    }
    final etat = ref.watch(fournisseurControleurDeLHistoriqueDesClotures);
    final marge = ClasseDeLargeur.depuisLargeur(MediaQuery.sizeOf(context).width).margeEcran;
    return Scaffold(
      appBar: AppBar(title: const Text("Historique des clôtures")),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: EdgeInsets.all(marge),
              children: [
                SegmentedButton<PeriodeDeRapport>(
                  segments: [
                    for (final option in PeriodeDeRapport.values)
                      ButtonSegment(
                        value: option,
                        label: Text(LibellesDeRapports.periode(option)),
                      ),
                  ],
                  selected: {etat.periode},
                  onSelectionChanged: (choix) {
                    ref
                        .read(fournisseurControleurDeLHistoriqueDesClotures.notifier)
                        .choisirLaPeriode(choix.first);
                  },
                ),
                const SizedBox(height: ESPACE_16),
                ..._contenu(etat.historique, etat.estEnChargement, etat.messageDErreur),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _contenu(
    HistoriqueDesClotures historique,
    bool estEnChargement,
    String? message,
  ) {
    if (message != null) {
      return [BandeauErreur(message: message)];
    }
    if (estEnChargement) {
      return const [Squelette(hauteur: 72), SizedBox(height: ESPACE_8), Squelette(hauteur: 72)];
    }
    if (historique.estVide) {
      return const [
        EtatVide(
          icone: NomIcone.especes,
          titre: "Aucune clôture",
          message: "Aucune caisse n'a été clôturée sur cette période.",
        ),
      ];
    }
    final jetons = context.jetons;
    return [
      Text(
        "${historique.nombreDeJoursAvecEcart} jour(s) avec écart sur ${historique.jours.length} · "
        "écart cumulé ${historique.ecartTotal.formater()}",
        style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
      ),
      const SizedBox(height: ESPACE_12),
      for (final jour in historique.jours) ...[
        _TuileDeJour(jour: jour),
        const SizedBox(height: ESPACE_8),
      ],
    ];
  }
}

class _TuileDeJour extends StatelessWidget {
  const _TuileDeJour({required this.jour});

  final JourDeCloture jour;

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    final cloture = jour.retenue;
    var couleurDeLEcart = jetons.avertissement;
    if (cloture.estJuste) {
      couleurDeLEcart = jetons.succes;
    }
    final note = cloture.note;
    var qui = "${jour.clotureParNom} à ${FormatageDHistorique.heure(cloture.creeLe)}";
    if (jour.aEteRefaite) {
      qui = "$qui · refaite (${jour.nombreDeClotures} clôtures)";
    }
    return Container(
      padding: const EdgeInsets.all(ESPACE_12),
      decoration: BoxDecoration(
        color: jetons.surface,
        borderRadius: BorderRadius.circular(RAYON_CARTE),
        border: Border.all(color: jetons.bordure),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  cloture.jour.formaterFrancais(),
                  style: JetonsTypographie.titre3.copyWith(color: jetons.texte),
                ),
              ),
              Text(
                cloture.totalDesVentes.formater(),
                style: JetonsTypographie.titre3.copyWith(color: jetons.texte),
              ),
            ],
          ),
          Text(
            FormatageDeCloture.ecart(cloture.ecart),
            style: JetonsTypographie.corps.copyWith(color: couleurDeLEcart),
          ),
          Text(
            "Comptées ${cloture.especesComptees.formater()} pour "
            "${cloture.especesAttendues.formater()} attendues",
            style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
          ),
          Text(qui, style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux)),
          if (note != null)
            Text(
              "« $note »",
              style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
            ),
        ],
      ),
    );
  }
}
