import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/synchronisation/presentation/controleur_de_la_synchro_auto.dart";
import "package:go_mystock/fonctionnalites/synchronisation/presentation/etat_de_la_synchro_auto.dart";
import "package:go_mystock/noyau/composants/icone_go_mystock.dart";
import "package:go_mystock/noyau/composants/nom_icone.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";

// affiche clairement l'etat de sauvegarde (« Sauvegardé à 14 h 05 » ou « En attente de connexion »)
class CarteDeSynchro extends ConsumerStatefulWidget {
  const CarteDeSynchro({super.key});

  @override
  ConsumerState<CarteDeSynchro> createState() => _EtatCarteDeSynchro();

  static String libelleDeLEtat(EtatDeLaSynchroAuto etat) {
    if (etat.estEnCours) {
      return "Synchronisation en cours";
    }
    if (etat.estHorsLigne) {
      return "En attente de connexion";
    }
    if (etat.nombreBloquees > 0) {
      return "${etat.nombreBloquees} opération(s) bloquée(s), voyez le gérant";
    }
    if (etat.nombreEnAttente > 0) {
      return "${etat.nombreEnAttente} opération(s) en attente d'envoi";
    }
    return "Tout est sauvegardé";
  }

  static String libelleDeLHeure(DateTime? instant, {bool horsLigne = false}) {
    if (horsLigne) {
      return "En attente de connexion";
    }
    if (instant == null) {
      return "Pas encore sauvegardé depuis l'ouverture";
    }
    // le senegal est en utc sans heure d'ete : l'heure utc est l'heure locale
    final heure = instant.toUtc().hour.toString().padLeft(2, "0");
    final minute = instant.toUtc().minute.toString().padLeft(2, "0");
    return "Sauvegardé à $heure h $minute";
  }
}

class _EtatCarteDeSynchro extends ConsumerState<CarteDeSynchro> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(fournisseurControleurDeLaSynchroAuto.notifier).rafraichirLesCompteurs(),
    );
  }

  Future<void> _restaurer() async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (dialogue) => AlertDialog(
        title: const Text("Restaurer la boutique ?"),
        content: const Text(
          "Les produits, lots, ventes et crédits sauvegardés en ligne seront récupérés sur ce téléphone.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogue).pop(false),
            child: const Text("Annuler"),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogue).pop(true),
            child: const Text("Restaurer"),
          ),
        ],
      ),
    );
    if (confirme != true || !mounted) {
      return;
    }
    final erreur = await ref
        .read(fournisseurControleurDeLaSynchroAuto.notifier)
        .restaurerDepuisCloud();
    if (!mounted) {
      return;
    }
    var texte = "Boutique restaurée depuis la sauvegarde en ligne.";
    if (erreur != null) {
      texte = erreur;
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texte)));
  }

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    final etat = ref.watch(fournisseurControleurDeLaSynchroAuto);
    final controleur = ref.read(fournisseurControleurDeLaSynchroAuto.notifier);
    final message = etat.message;
    final synchroActive = ref.watch(fournisseurSynchroActivee);
    VoidCallback? surClic;
    VoidCallback? surRestauration;
    if (!etat.estEnCours) {
      surClic = () => controleur.declencher(estManuel: true);
      surRestauration = _restaurer;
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
                  CarteDeSynchro.libelleDeLEtat(etat),
                  style: JetonsTypographie.titre3.copyWith(color: jetons.texte),
                ),
              ),
            ],
          ),
          const SizedBox(height: ESPACE_4),
          Text(
            CarteDeSynchro.libelleDeLHeure(etat.derniereReussiteLe, horsLigne: etat.estHorsLigne),
            style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
          ),
          if (message != null && message != "En attente de connexion") ...[
            const SizedBox(height: ESPACE_4),
            Text(
              message,
              style: JetonsTypographie.corpsPetit.copyWith(color: jetons.erreur),
            ),
          ],
          const SizedBox(height: ESPACE_8),
          Wrap(
            spacing: ESPACE_8,
            runSpacing: ESPACE_8,
            children: [
              OutlinedButton(
                onPressed: surClic,
                child: const Text("Synchroniser"),
              ),
              if (synchroActive)
                TextButton(
                  onPressed: surRestauration,
                  child: const Text("Restaurer"),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
