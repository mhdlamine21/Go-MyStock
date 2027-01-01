import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/catalogue/presentation/feuille_de_perte.dart";
import "package:go_mystock/fonctionnalites/rapports/domaine/entites/declaration_de_perte.dart";
import "package:go_mystock/fonctionnalites/rapports/domaine/entites/periode_de_rapport.dart";
import "package:go_mystock/fonctionnalites/rapports/presentation/controleur_de_l_historique_des_pertes.dart";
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

// journal des sorties declarees : chaque ligne dit qui, quand, combien et pourquoi
class EcranDeLHistoriqueDesPertes extends ConsumerStatefulWidget {
  const EcranDeLHistoriqueDesPertes({super.key});

  @override
  ConsumerState<EcranDeLHistoriqueDesPertes> createState() => _EtatEcranDeLHistorique();
}

class _EtatEcranDeLHistorique extends ConsumerState<EcranDeLHistoriqueDesPertes> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(fournisseurControleurDeLHistoriqueDesPertes.notifier).charger(),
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
          message: "Connectez-vous pour voir l'historique.",
        ),
      );
    }
    final etat = ref.watch(fournisseurControleurDeLHistoriqueDesPertes);
    final marge = ClasseDeLargeur.depuisLargeur(MediaQuery.sizeOf(context).width).margeEcran;
    return Scaffold(
      appBar: AppBar(title: const Text("Historique des pertes")),
      body: ListView(
        padding: EdgeInsets.all(marge),
        children: [
          SegmentedButton<PeriodeDeRapport>(
            segments: [
              for (final option in PeriodeDeRapport.values)
                ButtonSegment(value: option, label: Text(LibellesDeRapports.periode(option))),
            ],
            selected: {etat.periode},
            onSelectionChanged: (choix) {
              ref
                  .read(fournisseurControleurDeLHistoriqueDesPertes.notifier)
                  .choisirLaPeriode(choix.first);
            },
          ),
          const SizedBox(height: ESPACE_16),
          ..._contenu(etat.declarations, etat.estEnChargement, etat.messageDErreur),
        ],
      ),
    );
  }

  List<Widget> _contenu(
    List<DeclarationDePerte> declarations,
    bool estEnChargement,
    String? message,
  ) {
    if (message != null) {
      return [BandeauErreur(message: message)];
    }
    if (estEnChargement) {
      return const [Squelette(hauteur: 72), SizedBox(height: ESPACE_8), Squelette(hauteur: 72)];
    }
    if (declarations.isEmpty) {
      return const [
        EtatVide(
          icone: NomIcone.perte,
          titre: "Aucune déclaration",
          message: "Aucune perte, casse ou don déclaré sur cette période.",
        ),
      ];
    }
    return [
      for (final declaration in declarations) ...[
        _TuileDeDeclaration(declaration: declaration),
        const SizedBox(height: ESPACE_8),
      ],
    ];
  }
}

class _TuileDeDeclaration extends StatelessWidget {
  const _TuileDeDeclaration({required this.declaration});

  final DeclarationDePerte declaration;

  String get _quantite {
    return FormatageDHistorique.quantite(
      declaration.quantite,
      declaration.diviseurDePrix,
      declaration.unite,
    );
  }

  String get _jourEtHeure {
    final instant = declaration.declareLe;
    final jour = instant.day.toString().padLeft(2, "0");
    final mois = instant.month.toString().padLeft(2, "0");
    return "$jour/$mois ${FormatageDHistorique.heure(instant)}";
  }

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    final valeur = declaration.valeurDAchat;
    final type = MotifsDePerte.libelleDuType(declaration.type);
    var droite = "";
    if (valeur != null) {
      droite = valeur.formater();
    }
    return Semantics(
      container: true,
      label: "$type de $_quantite ${declaration.produitLibelle}, motif ${declaration.motif}, "
          "déclaré par ${declaration.declarantNom} le $_jourEtHeure",
      excludeSemantics: true,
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
                    "$_quantite × ${declaration.produitLibelle}",
                    style: JetonsTypographie.titre3.copyWith(color: jetons.texte),
                  ),
                  const SizedBox(height: ESPACE_4),
                  Text(
                    "$type · ${declaration.motif}",
                    style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
                  ),
                  Text(
                    "${declaration.declarantNom} · $_jourEtHeure",
                    style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
                  ),
                ],
              ),
            ),
            const SizedBox(width: ESPACE_8),
            Text(droite, style: JetonsTypographie.titre3.copyWith(color: jetons.texte)),
          ],
        ),
      ),
    );
  }
}
