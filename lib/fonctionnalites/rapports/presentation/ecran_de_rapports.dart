import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/rapports/domaine/entites/periode_de_rapport.dart";
import "package:go_mystock/fonctionnalites/rapports/domaine/entites/rapport.dart";
import "package:go_mystock/fonctionnalites/rapports/presentation/controleur_de_rapports.dart";
import "package:go_mystock/fonctionnalites/rapports/presentation/libelles_de_rapports.dart";
import "package:go_mystock/fonctionnalites/ventes/presentation/composants_de_caisse.dart";
import "package:go_mystock/noyau/composants/bandeau_erreur.dart";
import "package:go_mystock/noyau/composants/etat_vide.dart";
import "package:go_mystock/noyau/composants/nom_icone.dart";
import "package:go_mystock/noyau/composants/squelette.dart";
import "package:go_mystock/noyau/composants/tuile_kpi.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/theme/classe_de_largeur.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";

class EcranDeRapports extends ConsumerStatefulWidget {
  const EcranDeRapports({super.key});

  @override
  ConsumerState<EcranDeRapports> createState() => _EtatEcranDeRapports();
}

class _EtatEcranDeRapports extends ConsumerState<EcranDeRapports> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(fournisseurControleurDeRapports.notifier).charger());
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(fournisseurSession);
    if (session == null) {
      return const Scaffold(
        body: EtatVide(
          icone: NomIcone.cadenas,
          titre: "Connexion requise",
          message: "Connectez-vous pour voir les rapports.",
        ),
      );
    }
    final etat = ref.watch(fournisseurControleurDeRapports);
    final marge = ClasseDeLargeur.depuisLargeur(MediaQuery.sizeOf(context).width).margeEcran;
    return Scaffold(
      appBar: AppBar(title: const Text("Rapports")),
      body: ListView(
        padding: EdgeInsets.all(marge),
        children: [
          _selecteurDePeriode(etat.periode),
          const SizedBox(height: ESPACE_16),
          ..._contenu(etat.rapport, etat.estEnChargement, etat.messageDErreur),
        ],
      ),
    );
  }

  Widget _selecteurDePeriode(PeriodeDeRapport periode) {
    return SegmentedButton<PeriodeDeRapport>(
      segments: [
        for (final option in PeriodeDeRapport.values)
          ButtonSegment(value: option, label: Text(LibellesDeRapports.periode(option))),
      ],
      selected: {periode},
      onSelectionChanged: (choix) {
        ref.read(fournisseurControleurDeRapports.notifier).choisirLaPeriode(choix.first);
      },
    );
  }

  List<Widget> _contenu(RapportDeBoutique? rapport, bool estEnChargement, String? message) {
    if (message != null) {
      return [BandeauErreur(message: message)];
    }
    if (estEnChargement && rapport == null) {
      return const [Squelette(hauteur: 96), SizedBox(height: ESPACE_12), Squelette(hauteur: 96)];
    }
    if (rapport == null) {
      return const [];
    }
    final ventes = rapport.ventes;
    final pertes = rapport.pertes;
    return [
      if (ventes != null) ..._sectionDesVentes(ventes),
      if (ventes != null && pertes != null) const SizedBox(height: ESPACE_24),
      if (pertes != null) ..._sectionDesPertes(pertes),
    ];
  }

  List<Widget> _sectionDesVentes(RapportDeVentes ventes) {
    final jetons = context.jetons;
    return [
      _titre("Ventes"),
      const SizedBox(height: ESPACE_8),
      Wrap(
        spacing: ESPACE_12,
        runSpacing: ESPACE_12,
        children: [
          _tuile(
            TuileKpi(
              libelle: LibellesDeRapports.nombreDeVentes(ventes.nombreDeVentes),
              valeur: ventes.total.formater(),
              icone: NomIcone.vente,
            ),
          ),
          _tuile(
            TuileKpi(
              libelle: "Panier moyen",
              valeur: ventes.panierMoyen.formater(),
              icone: NomIcone.recu,
            ),
          ),
        ],
      ),
      const SizedBox(height: ESPACE_12),
      for (final ligne in ventes.parMode)
        _ligne(
          SelecteurDeModeDePaiement.libelle(ligne.mode),
          "${ligne.total.formater()} · ${LibellesDeRapports.nombreDeVentes(ligne.nombre)}",
        ),
      if (ventes.nombreAnnulees > 0) ...[
        const SizedBox(height: ESPACE_8),
        Text(
          "${ventes.nombreAnnulees} annulée(s) pour ${ventes.totalAnnule.formater()}, "
          "non comptées dans le total.",
          style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
        ),
      ],
      if (ventes.nombreDeVentes == 0) ...[
        const SizedBox(height: ESPACE_8),
        Text(
          "Aucune vente sur cette période.",
          style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
        ),
      ],
    ];
  }

  List<Widget> _sectionDesPertes(RapportDePertes pertes) {
    final jetons = context.jetons;
    final total = pertes.valeurTotale;
    return [
      _titre("Pertes, casses et dons"),
      const SizedBox(height: ESPACE_8),
      if (pertes.lignes.isEmpty)
        Text(
          "Aucune sortie déclarée sur cette période.",
          style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
        ),
      for (final ligne in pertes.lignes) _lignePerte(ligne),
      if (total != null) ...[
        const SizedBox(height: ESPACE_8),
        _ligne("Valeur d'achat totale", total.formater()),
      ],
      if (pertes.coutsIncomplets) ...[
        const SizedBox(height: ESPACE_4),
        Text(
          "Certains lots n'ont pas de prix d'achat : la valeur est sous-estimée.",
          style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
        ),
      ],
    ];
  }

  Widget _lignePerte(PerteParMotif ligne) {
    final valeur = ligne.valeurDAchat;
    var detail = LibellesDeRapports.nombreDeSorties(ligne.nombreDeSorties);
    if (valeur != null) {
      detail = "${valeur.formater()} · $detail";
    }
    return _ligne(ligne.motif, detail);
  }

  Widget _titre(String texte) {
    return Text(texte, style: JetonsTypographie.titre2.copyWith(color: context.jetons.texte));
  }

  Widget _tuile(Widget tuile) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 140, maxWidth: 280),
      child: tuile,
    );
  }

  Widget _ligne(String gauche, String droite) {
    final jetons = context.jetons;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: CIBLE_MINIMUM),
      child: Row(
        children: [
          Expanded(
            child: Text(gauche, style: JetonsTypographie.corps.copyWith(color: jetons.texte)),
          ),
          const SizedBox(width: ESPACE_8),
          Flexible(
            child: Text(
              droite,
              textAlign: TextAlign.end,
              style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
            ),
          ),
        ],
      ),
    );
  }
}
