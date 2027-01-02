import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/conditionnement.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/fiche_de_produit.dart";
import "package:go_mystock/fonctionnalites/catalogue/donnees/depot_de_conditionnements_local.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";
import "package:go_mystock/noyau/types/unite_de_saisie.dart";

class SectionConditionnements extends ConsumerStatefulWidget {
  const SectionConditionnements({super.key, required this.fiche});

  final FicheDeProduit fiche;

  @override
  ConsumerState<SectionConditionnements> createState() => _EtatSectionConditionnements();
}

class _EtatSectionConditionnements extends ConsumerState<SectionConditionnements> {
  List<Conditionnement> _liste = const [];

  @override
  void initState() {
    super.initState();
    Future.microtask(_charger);
  }

  Future<void> _charger() async {
    final liste = await ref
        .read(fournisseurDepotDeConditionnements)
        .lister(widget.fiche.declinaisonId);
    if (!mounted) {
      return;
    }
    setState(() => _liste = liste);
  }

  Future<void> _ajouter() async {
    final nom = TextEditingController();
    final quantite = TextEditingController();
    var unite = widget.fiche.unite.uniteDePrix;
    final options = UniteDeSaisie.pour(unite.famille);
    final confirme = await showDialog<bool>(
      context: context,
      builder: (dialogue) => StatefulBuilder(
        builder: (contexte, maj) => AlertDialog(
          title: const Text("Ajouter un conditionnement"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: nom,
                  decoration: const InputDecoration(
                    labelText: "Nom (ex. sac, carton)",
                  ),
                ),
                const SizedBox(height: ESPACE_12),
                if (options.length > 1)
                  Wrap(
                    spacing: ESPACE_8,
                    children: [
                      for (final option in options)
                        ChoiceChip(
                          label: Text(option.symbole),
                          selected: unite == option,
                          onSelected: (_) => maj(() => unite = option),
                        ),
                    ],
                  ),
                TextField(
                  controller: quantite,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: "Contenu (${unite.symbole})",
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogue).pop(false),
              child: const Text("Annuler"),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogue).pop(true),
              child: const Text("Ajouter"),
            ),
          ],
        ),
      ),
    );
    final texteNom = nom.text;
    final enBase = unite.enBase(quantite.text);
    nom.dispose();
    quantite.dispose();
    if (confirme != true || enBase == null || enBase <= 0 || texteNom.trim().isEmpty) {
      return;
    }
    await ref.read(fournisseurDepotDeConditionnements).ajouter(
          declinaisonId: widget.fiche.declinaisonId,
          nom: texteNom,
          quantiteEnBase: enBase,
        );
    await _charger();
  }

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: ESPACE_24),
        Text(
          "Sacs et cartons",
          style: JetonsTypographie.titre3.copyWith(color: jetons.texte),
        ),
        const SizedBox(height: ESPACE_4),
        Text(
          "Le stock reste compté en unité de base.",
          style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
        ),
        const SizedBox(height: ESPACE_8),
        for (final cond in _liste)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(cond.libelleComplet(widget.fiche.unite)),
            trailing: IconButton(
              tooltip: "Supprimer",
              icon: Icon(Icons.delete_outline, color: jetons.erreur),
              onPressed: () async {
                await ref.read(fournisseurDepotDeConditionnements).supprimer(cond.id);
                await _charger();
              },
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _ajouter,
            icon: const Icon(Icons.add),
            label: const Text("Ajouter un sac ou carton"),
          ),
        ),
      ],
    );
  }
}
