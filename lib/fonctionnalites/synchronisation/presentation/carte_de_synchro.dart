import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/synchronisation/presentation/controleur_de_la_synchro_auto.dart";
import "package:go_mystock/fonctionnalites/synchronisation/presentation/etat_de_la_synchro_auto.dart";
import "package:go_mystock/noyau/composants/icone_go_mystock.dart";
import "package:go_mystock/noyau/composants/nom_icone.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";

// l'etat de la synchronisation dit toujours combien d'operations attendent, jamais un simple « ok »
class CarteDeSynchro extends ConsumerStatefulWidget {
  const CarteDeSynchro({super.key});

  @override
  ConsumerState<CarteDeSynchro> createState() => _EtatCarteDeSynchro();
}

class _EtatCarteDeSynchro extends ConsumerState<CarteDeSynchro> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(fournisseurControleurDeLaSynchroAuto.notifier).rafraichirLesCompteurs(),
    );
  }

  static String libelleDeLEtat(EtatDeLaSynchroAuto etat) {
    if (etat.estEnCours) {
      return "Synchronisation en cours…";
    }
    if (etat.nombreBloquees > 0) {
      return "${etat.nombreBloquees} opération(s) bloquée(s), voyez le gérant";
    }
    if (etat.nombreEnAttente > 0) {
      return "${etat.nombreEnAttente} opération(s) en attente d'envoi";
    }
    return "Tout est envoyé";
  }

  static String libelleDeLHeure(DateTime? instant) {
    if (instant == null) {
      return "Pas encore synchronisé depuis l'ouverture";
    }
    // le senegal est en utc sans heure d'ete : l'heure utc est l'heure locale
    final heure = instant.toUtc().hour.toString().padLeft(2, "0");
    final minute = instant.toUtc().minute.toString().padLeft(2, "0");
    return "Dernière réussite à $heure:$minute";
  }

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    final etat = ref.watch(fournisseurControleurDeLaSynchroAuto);
    final controleur = ref.read(fournisseurControleurDeLaSynchroAuto.notifier);
    final message = etat.message;
    VoidCallback? surClic;
    if (!etat.estEnCours) {
      surClic = () => controleur.declencher(estManuel: true);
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
              IconeGoMyStock(NomIcone.synchro, couleur: jetons.texteDoux),
              const SizedBox(width: ESPACE_8),
              Expanded(
                child: Text(
                  libelleDeLEtat(etat),
                  style: JetonsTypographie.titre3.copyWith(color: jetons.texte),
                ),
              ),
            ],
          ),
          const SizedBox(height: ESPACE_4),
          Text(
            libelleDeLHeure(etat.derniereReussiteLe),
            style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
          ),
          if (message != null) ...[
            const SizedBox(height: ESPACE_4),
            Text(
              message,
              style: JetonsTypographie.corpsPetit.copyWith(color: jetons.erreur),
            ),
          ],
          const SizedBox(height: ESPACE_8),
          OutlinedButton(
            onPressed: surClic,
            child: const Text("Synchroniser maintenant"),
          ),
        ],
      ),
    );
  }
}
