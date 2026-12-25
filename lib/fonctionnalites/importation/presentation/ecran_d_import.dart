import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/importation/domaine/entites/produit_a_importer.dart";
import "package:go_mystock/fonctionnalites/importation/presentation/controleur_d_import.dart";
import "package:go_mystock/fonctionnalites/importation/presentation/etat_d_import.dart";
import "package:go_mystock/fonctionnalites/importation/presentation/libelles_d_import.dart";
import "package:go_mystock/noyau/composants/bandeau_erreur.dart";
import "package:go_mystock/noyau/composants/bouton_principal.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";

// importer un fichier de produits : on voit d'abord ce qui sera créé et ce qui est refusé
class EcranDImport extends ConsumerWidget {
  const EcranDImport({super.key});

  static const int _ERREURS_AFFICHEES_AU_MAXIMUM = 50;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final etat = ref.watch(fournisseurControleurDImport);
    final controleur = ref.read(fournisseurControleurDImport.notifier);
    final erreur = etat.messageDErreur;
    return Scaffold(
      appBar: AppBar(title: const Text("Importer des produits")),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.all(ESPACE_16),
              children: [
                if (erreur != null) ...[
                  BandeauErreur(message: erreur),
                  const SizedBox(height: ESPACE_12),
                ],
                ..._contenu(context, etat, controleur),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _contenu(BuildContext context, EtatDImport etat, ControleurDImport controleur) {
    final bilan = etat.bilan;
    if (bilan != null) {
      return _bilan(context, bilan, controleur);
    }
    final apercu = etat.apercu;
    if (apercu != null) {
      return _apercu(context, etat, apercu, controleur);
    }
    return _consignes(context, controleur);
  }

  List<Widget> _consignes(BuildContext context, ControleurDImport controleur) {
    final jetons = context.jetons;
    return [
      Text(
        "Le fichier doit être un CSV (export Excel possible) avec une ligne d'en-tête.",
        style: JetonsTypographie.corps.copyWith(color: jetons.texte),
      ),
      const SizedBox(height: ESPACE_12),
      Text(
        "Colonnes reconnues : nom, prix, unité (pièce ou kg), catégorie, code-barres, seuil. "
        "Seules « nom » et « prix » sont obligatoires. 500 produits au maximum par fichier.",
        style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
      ),
      const SizedBox(height: ESPACE_12),
      Text(
        "Rien n'est enregistré avant votre confirmation.",
        style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
      ),
      const SizedBox(height: ESPACE_24),
      BoutonPrincipal(libelle: "Choisir un fichier", auClic: controleur.choisirUnFichier),
    ];
  }

  List<Widget> _apercu(
    BuildContext context,
    EtatDImport etat,
    ApercuDImport apercu,
    ControleurDImport controleur,
  ) {
    final jetons = context.jetons;
    final nombreDeProduits = apercu.produits.length;
    final nombreDErreurs = apercu.erreurs.length;
    return [
      Text(
        "$nombreDeProduits produit(s) prêt(s) à créer",
        style: JetonsTypographie.titre3.copyWith(color: jetons.texte),
      ),
      if (nombreDErreurs > 0) ...[
        const SizedBox(height: ESPACE_4),
        Text(
          "$nombreDErreurs ligne(s) refusée(s), elles seront ignorées",
          style: JetonsTypographie.corps.copyWith(color: jetons.erreur),
        ),
        const SizedBox(height: ESPACE_12),
        ..._listeDErreurs(context, apercu.erreurs),
      ],
      const SizedBox(height: ESPACE_24),
      BoutonPrincipal(
        libelle: "Créer $nombreDeProduits produit(s)",
        estEnChargement: etat.estEnTravail,
        auClic: controleur.confirmer,
      ),
      const SizedBox(height: ESPACE_12),
      OutlinedButton(
        onPressed: controleur.recommencer,
        child: const Text("Choisir un autre fichier"),
      ),
    ];
  }

  List<Widget> _bilan(BuildContext context, BilanDImport bilan, ControleurDImport controleur) {
    final jetons = context.jetons;
    return [
      Text(
        "${bilan.nombreCrees} produit(s) créé(s)",
        style: JetonsTypographie.titre3.copyWith(color: jetons.texte),
      ),
      if (bilan.erreurs.isNotEmpty) ...[
        const SizedBox(height: ESPACE_4),
        Text(
          "${bilan.erreurs.length} ligne(s) n'ont pas pu être créées",
          style: JetonsTypographie.corps.copyWith(color: jetons.erreur),
        ),
        const SizedBox(height: ESPACE_12),
        ..._listeDErreurs(context, bilan.erreurs),
      ],
      const SizedBox(height: ESPACE_24),
      BoutonPrincipal(libelle: "Terminer", auClic: () => Navigator.of(context).pop()),
    ];
  }

  List<Widget> _listeDErreurs(BuildContext context, List<ErreurDeLigneImport> erreurs) {
    final jetons = context.jetons;
    final lignes = <Widget>[];
    for (final erreur in erreurs.take(_ERREURS_AFFICHEES_AU_MAXIMUM)) {
      lignes.add(
        Padding(
          padding: const EdgeInsets.only(bottom: ESPACE_4),
          child: Text(
            "Ligne ${erreur.numeroDeLigne} : ${LibellesDImport.pourLigne(erreur.code)}",
            style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texte),
          ),
        ),
      );
    }
    final reste = erreurs.length - _ERREURS_AFFICHEES_AU_MAXIMUM;
    if (reste > 0) {
      lignes.add(
        Text(
          "… et $reste autre(s) ligne(s)",
          style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
        ),
      );
    }
    return lignes;
  }
}
