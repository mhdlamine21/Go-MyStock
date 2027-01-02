import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/conditionnement.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/fiche_de_produit.dart";
import "package:go_mystock/fonctionnalites/catalogue/donnees/depot_de_conditionnements_local.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";
import "package:go_mystock/noyau/types/unite_de_saisie.dart";

// gestion simple des sacs, cartons, bidons et rouleaux avec prix propre par emballage
class SectionConditionnements extends ConsumerStatefulWidget {
  const SectionConditionnements({super.key, required this.fiche});

  final FicheDeProduit fiche;

  @override
  ConsumerState<SectionConditionnements> createState() => _EtatSectionConditionnements();
}

class _EtatSectionConditionnements extends ConsumerState<SectionConditionnements> {
  List<Conditionnement> _liste = const [];
  ModeDeVenteProduit _modeVente = ModeDeVenteProduit.detail;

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
    setState(() {
      _liste = liste;
      if (liste.isNotEmpty && _modeVente == ModeDeVenteProduit.detail) {
        _modeVente = ModeDeVenteProduit.lesDeux;
      }
    });
  }

  Future<void> _ajouter({ModeleConditionnement? modele}) async {
    final nom = TextEditingController(text: modele?.nom ?? "");
    var unite = widget.fiche.unite.uniteDePrix;
    final quantite = TextEditingController();
    if (modele != null) {
      final valeur = modele.quantiteEnBase / unite.facteur;
      var texte = valeur.toStringAsFixed(3);
      while (texte.endsWith("0")) {
        texte = texte.substring(0, texte.length - 1);
      }
      if (texte.endsWith(".")) {
        texte = texte.substring(0, texte.length - 1);
      }
      quantite.text = texte;
    }
    final prix = TextEditingController();
    final options = UniteDeSaisie.pour(unite.famille);
    final confirme = await showDialog<bool>(
      context: context,
      builder: (dialogue) => StatefulBuilder(
        builder: (contexte, maj) => AlertDialog(
          title: const Text("Ajouter un emballage"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: nom,
                  decoration: const InputDecoration(
                    labelText: "Nom (ex. sac, carton, bidon)",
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
                const SizedBox(height: ESPACE_12),
                TextField(
                  controller: prix,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: "Prix de vente de cet emballage (FCFA)",
                    helperText: "Facultatif. Peut différer du prix au détail.",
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
    final prixEmballage = int.tryParse(prix.text.trim());
    nom.dispose();
    quantite.dispose();
    prix.dispose();
    if (confirme != true || enBase == null || enBase <= 0 || texteNom.trim().isEmpty) {
      return;
    }
    int? prixValide;
    if (prixEmballage != null && prixEmballage > 0) {
      prixValide = prixEmballage;
    }
    await ref.read(fournisseurDepotDeConditionnements).ajouter(
          declinaisonId: widget.fiche.declinaisonId,
          nom: texteNom,
          quantiteEnBase: enBase,
          prixDeVente: prixValide,
        );
    await _charger();
  }

  String _libelleModele(ModeleConditionnement modele) {
    final fact = widget.fiche.unite.diviseurDePrix;
    if (fact == 1) {
      return "${modele.nom} ${modele.quantiteEnBase}";
    }
    return "${modele.nom} ${modele.quantiteEnBase ~/ fact} ${widget.fiche.unite.uniteDePrix.symbole}";
  }

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    final modeles = Conditionnement.modelesPour(widget.fiche.unite);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: ESPACE_24),
        Text(
          "Vendu en :",
          style: JetonsTypographie.titre3.copyWith(color: jetons.texte),
        ),
        const SizedBox(height: ESPACE_8),
        Wrap(
          spacing: ESPACE_8,
          children: [
            for (final mode in ModeDeVenteProduit.values)
              ChoiceChip(
                label: Text(mode.libelle),
                selected: _modeVente == mode,
                onSelected: (_) => setState(() => _modeVente = mode),
              ),
          ],
        ),
        if (_modeVente != ModeDeVenteProduit.detail || _liste.isNotEmpty) ...[
          const SizedBox(height: ESPACE_12),
          Text(
            "Modèles rapides (le stock reste en unité de base) :",
            style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
          ),
          const SizedBox(height: ESPACE_8),
          Wrap(
            spacing: ESPACE_8,
            runSpacing: ESPACE_8,
            children: [
              for (final modele in modeles)
                ActionChip(
                  avatar: const Icon(Icons.inventory_2_outlined, size: 16),
                  label: Text(_libelleModele(modele)),
                  onPressed: () => _ajouter(modele: modele),
                ),
              ActionChip(
                avatar: const Icon(Icons.add, size: 16),
                label: const Text("Autre"),
                onPressed: _ajouter,
              ),
            ],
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
                  final confirme = await showDialog<bool>(
                    context: context,
                    builder: (dialogue) => AlertDialog(
                      title: const Text("Supprimer cet emballage ?"),
                      content: Text(cond.libelleComplet(widget.fiche.unite)),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(dialogue).pop(false),
                          child: const Text("Annuler"),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.of(dialogue).pop(true),
                          child: const Text("Supprimer"),
                        ),
                      ],
                    ),
                  );
                  if (confirme != true) {
                    return;
                  }
                  await ref.read(fournisseurDepotDeConditionnements).supprimer(cond.id);
                  await _charger();
                },
              ),
            ),
        ],
      ],
    );
  }
}
