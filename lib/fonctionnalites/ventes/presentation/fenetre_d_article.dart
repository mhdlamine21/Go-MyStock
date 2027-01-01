import "package:flutter/material.dart";
import "package:flutter/services.dart";

import "package:go_mystock/fonctionnalites/catalogue/presentation/saisies_de_catalogue.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/ligne_de_panier.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";
import "package:go_mystock/noyau/types/unite_de_saisie.dart";

class SaisieDArticle {
  const SaisieDArticle({required this.quantite, required this.prix});

  final Quantite quantite;
  final Montant prix;
}

class FenetreDArticle extends StatefulWidget {
  const FenetreDArticle({super.key, required this.ligne});

  final LigneDePanier ligne;

  @override
  State<FenetreDArticle> createState() => _EtatFenetreDArticle();
}

class _EtatFenetreDArticle extends State<FenetreDArticle> {
  final _quantite = TextEditingController();
  final _prix = TextEditingController();
  late UniteDeSaisie _unite;
  bool _quantiteModifiee = false;
  String? _erreur;

  // la quantite proposee est convertie ; un nombre tape est garde (5 puis « t »)
  void _changerUnite(UniteDeSaisie unite) {
    setState(() {
      final base = _unite.enBase(_quantite.text);
      if (!_quantiteModifiee && base != null) {
        var texte = (base / unite.facteur).toStringAsFixed(6);
        texte = texte.replaceAll(RegExp(r"0+$"), "").replaceAll(RegExp(r"\.$"), "");
        _quantite.text = texte.replaceAll(".", ",");
      }
      _unite = unite;
      _erreur = null;
    });
  }

  @override
  void initState() {
    super.initState();
    final ligne = widget.ligne;
    _unite = ligne.uniteDeBase.uniteDePrix;
    _quantite.text = SaisiesDeCatalogue.texteDeQuantite(ligne.quantite.unites, ligne.uniteDeBase);
    // le prix n'est jamais propose : seul un prix deja tape revient
    if (!ligne.prixASaisir) {
      _prix.text = "${ligne.prixUnitaire.francs}";
    }
  }

  @override
  void dispose() {
    _quantite.dispose();
    _prix.dispose();
    super.dispose();
  }

  String get _texteDuTotal {
    final unites = _unite.enBase(_quantite.text);
    final francs = int.tryParse(_prix.text);
    if (unites == null || francs == null) {
      return "—";
    }
    return Montant(francs).fois(unites, diviseur: widget.ligne.diviseurDePrix).formater();
  }

  void _valider() {
    final unites = _unite.enBase(_quantite.text);
    final francs = int.tryParse(_prix.text);
    if (unites == null || francs == null || francs <= 0) {
      setState(() => _erreur = "Vérifiez la quantité et le prix");
      return;
    }
    Navigator.of(context).pop(
      SaisieDArticle(quantite: Quantite(unites), prix: Montant(francs)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ligne = widget.ligne;
    final unites = UniteDeSaisie.pour(ligne.uniteDeBase.uniteDePrix.famille);
    final souhaite = ligne.prixSouhaite;
    final parUnite = ligne.uniteDeBase.uniteDePrix.symbole;
    return AlertDialog(
      title: Text(ligne.libelle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (unites.length > 1)
              Wrap(
                spacing: 8,
                children: [
                  for (final unite in unites)
                    ChoiceChip(
                      label: Text(unite.symbole),
                      selected: unite == _unite,
                      onSelected: (_) => _changerUnite(unite),
                    ),
                ],
              ),
            TextField(
              key: const Key("champ_quantite"),
              controller: _quantite,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: "Quantité (${_unite.symbole})"),
              onChanged: (_) => setState(() => _quantiteModifiee = true),
            ),
            TextField(
              key: const Key("champ_prix"),
              controller: _prix,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(9),
              ],
              decoration: InputDecoration(labelText: "Prix par $parUnite (FCFA)"),
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _valider(),
            ),
            if (souhaite != null) Text("Souhaité : ${souhaite.formater()}"),
            const SizedBox(height: 12),
            if (_erreur != null) Text(_erreur!, style: const TextStyle(color: Colors.red)),
            Text(
              "Total : $_texteDuTotal",
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text("Annuler")),
        TextButton(onPressed: _valider, child: const Text("Valider")),
      ],
    );
  }
}
