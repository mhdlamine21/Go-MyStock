import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/operation_en_attente.dart";
import "package:go_mystock/fonctionnalites/synchronisation/presentation/controleur_de_synchro.dart";
import "package:go_mystock/fonctionnalites/synchronisation/presentation/etat_de_synchro_gerant.dart";
import "package:go_mystock/fonctionnalites/synchronisation/presentation/feuille_d_ecartement.dart";
import "package:go_mystock/fonctionnalites/synchronisation/presentation/libelles_de_synchro.dart";
import "package:go_mystock/noyau/composants/bandeau_erreur.dart";
import "package:go_mystock/noyau/composants/etat_vide.dart";
import "package:go_mystock/noyau/composants/nom_icone.dart";
import "package:go_mystock/noyau/composants/pastille_statut.dart";
import "package:go_mystock/noyau/composants/squelette.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/theme/classe_de_largeur.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";

// la file d'envoi vue par le gerant : rien ne disparait, tout se relance ou s'ecarte avec trace
class EcranDeSynchro extends ConsumerStatefulWidget {
  const EcranDeSynchro({super.key});

  @override
  ConsumerState<EcranDeSynchro> createState() => _EtatEcranDeSynchro();
}

class _EtatEcranDeSynchro extends ConsumerState<EcranDeSynchro> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(fournisseurControleurDeSynchro.notifier).charger());
  }

  void _ecarter(OperationEnAttente operation) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => FeuilleDEcartement(operation: operation),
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
          message: "Connectez-vous pour voir la synchronisation.",
        ),
      );
    }
    ref.listen<EtatDeLEcranDeSynchro>(fournisseurControleurDeSynchro, (_, nouveau) {
      final succes = nouveau.messageDeSucces;
      if (succes != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(succes)));
        ref.read(fournisseurControleurDeSynchro.notifier).effacerMessages();
      }
    });
    final etat = ref.watch(fournisseurControleurDeSynchro);
    final controleur = ref.read(fournisseurControleurDeSynchro.notifier);
    final marge = ClasseDeLargeur.depuisLargeur(MediaQuery.sizeOf(context).width).margeEcran;
    return Scaffold(
      appBar: AppBar(title: const Text("Synchronisation")),
      body: RefreshIndicator(
        onRefresh: controleur.charger,
        child: ListView(
          padding: EdgeInsets.all(marge),
          children: _contenu(etat, controleur),
        ),
      ),
    );
  }

  List<Widget> _contenu(EtatDeLEcranDeSynchro etat, ControleurDeSynchro controleur) {
    final message = etat.messageDErreur;
    if (message != null) {
      return [BandeauErreur(message: message)];
    }
    if (etat.estEnChargement) {
      return const [Squelette(hauteur: 72), SizedBox(height: ESPACE_8), Squelette(hauteur: 72)];
    }
    final vue = etat.vue;
    if (vue.estVide) {
      return const [
        EtatVide(
          icone: NomIcone.synchro,
          titre: "Tout est envoyé",
          message: "Aucune opération en attente, bloquée ou écartée.",
        ),
      ];
    }
    final jetons = context.jetons;
    return [
      Text(
        LibellesDeSynchro.resume(vue.nombreEnAttente, vue.nombreBloquees, vue.nombreAbandonnees),
        style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
      ),
      const SizedBox(height: ESPACE_12),
      for (final operation in vue.operations) ...[
        _TuileDOperation(
          operation: operation,
          surRelance: () => controleur.relancer(operation.id),
          surEcartement: () => _ecarter(operation),
        ),
        const SizedBox(height: ESPACE_8),
      ],
    ];
  }
}

class _TuileDOperation extends StatelessWidget {
  const _TuileDOperation({
    required this.operation,
    required this.surRelance,
    required this.surEcartement,
  });

  final OperationEnAttente operation;
  final VoidCallback surRelance;
  final VoidCallback surEcartement;

  TypeDePastille get _typeDePastille {
    switch (operation.statut) {
      case StatutOperation.bloquee:
        return TypeDePastille.erreur;
      case StatutOperation.abandonnee:
        return TypeDePastille.neutre;
      case StatutOperation.enAttente:
        return TypeDePastille.info;
      case StatutOperation.envoyee:
        return TypeDePastille.succes;
    }
  }

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    final erreur = operation.derniereErreur;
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
                  LibellesDeSynchro.type(operation.typeDOperation),
                  style: JetonsTypographie.titre3.copyWith(color: jetons.texte),
                ),
              ),
              PastilleStatut(
                texte: LibellesDeSynchro.statut(operation.statut),
                type: _typeDePastille,
              ),
            ],
          ),
          Text(
            "${LibellesDeSynchro.date(operation.creeLe)} · "
            "${operation.tentatives} essai(s)",
            style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
          ),
          if (erreur != null) ...[
            const SizedBox(height: ESPACE_4),
            Text(
              erreur,
              style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
            ),
          ],
          if (operation.estBloquee) ...[
            const SizedBox(height: ESPACE_8),
            Wrap(
              spacing: ESPACE_8,
              runSpacing: ESPACE_8,
              children: [
                FilledButton(onPressed: surRelance, child: const Text("Relancer")),
                OutlinedButton(onPressed: surEcartement, child: const Text("Écarter")),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
