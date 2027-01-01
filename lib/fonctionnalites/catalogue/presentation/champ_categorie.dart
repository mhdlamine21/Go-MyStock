import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/noyau/injection/fournisseurs.dart";

// les categories deja utilisees, sans doublons de casse ou d'espaces
final fournisseurCategories = FutureProvider.autoDispose<List<String>>((ref) async {
  final session = ref.watch(fournisseurSession);
  if (session == null) {
    return [];
  }
  final base = ref.watch(fournisseurBaseLocale);
  final produits = await (base.select(base.produits)
        ..where((table) => table.boutiqueId.equals(session.boutiqueId)))
      .get();
  final parCle = <String, String>{};
  for (final produit in produits) {
    final nom = produit.categorie?.trim() ?? "";
    if (nom.isNotEmpty) {
      parCle.putIfAbsent(nom.toLowerCase(), () => nom);
    }
  }
  return parCle.values.toList()..sort();
});

class ChampCategorie extends ConsumerStatefulWidget {
  const ChampCategorie({super.key, required this.controleur});

  final TextEditingController controleur;

  @override
  ConsumerState<ChampCategorie> createState() => _EtatChampCategorie();
}

class _EtatChampCategorie extends ConsumerState<ChampCategorie> {
  @override
  Widget build(BuildContext context) {
    final connues = ref.watch(fournisseurCategories).valueOrNull ?? [];
    final choisie = widget.controleur.text.trim();
    final choix = <String>{...connues};
    if (choisie.isNotEmpty) {
      choix.add(choisie);
    }
    return Row(
      children: [
        Expanded(
          child: DropdownButtonFormField<String>(
            key: ValueKey("$choisie-${choix.length}"),
            initialValue: choisie,
            isExpanded: true,
            decoration: const InputDecoration(labelText: "Catégorie"),
            items: [
              const DropdownMenuItem(value: "", child: Text("Aucune")),
              for (final nom in choix) DropdownMenuItem(value: nom, child: Text(nom)),
            ],
            onChanged: (valeur) => setState(() => widget.controleur.text = valeur ?? ""),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.add),
          tooltip: "Ajouter une catégorie",
          onPressed: () => _ajouter(connues),
        ),
      ],
    );
  }

  Future<void> _ajouter(List<String> connues) async {
    var saisie = "";
    final nom = await showDialog<String>(
      context: context,
      builder: (dialogue) => AlertDialog(
        title: const Text("Nouvelle catégorie"),
        content: TextField(
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (valeur) => saisie = valeur,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogue).pop(),
            child: const Text("Annuler"),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogue).pop(saisie.trim()),
            child: const Text("Ajouter"),
          ),
        ],
      ),
    );
    if (nom == null || nom.isEmpty || !mounted) {
      return;
    }
    // « riz » reprend « Riz » s'il existe deja
    var retenu = nom;
    for (final connue in connues) {
      if (connue.toLowerCase() == nom.toLowerCase()) {
        retenu = connue;
      }
    }
    setState(() => widget.controleur.text = retenu);
  }
}
