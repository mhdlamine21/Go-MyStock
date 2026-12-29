import "package:flutter/material.dart";
import "package:flutter/services.dart";

import "package:go_mystock/fonctionnalites/ventes/domaine/entites/ligne_de_panier.dart";
import "package:go_mystock/noyau/types/montant.dart";

class BoutonDePrix extends StatelessWidget {
  const BoutonDePrix({super.key, required this.ligne, required this.surPrix});

  final LigneDePanier ligne;
  final ValueChanged<Montant> surPrix;

  @override
  Widget build(BuildContext context) {
    var parKilo = "";
    if (ligne.diviseurDePrix != 1) {
      parKilo = " / kg";
    }
    var libelle = "Saisir le prix$parKilo";
    if (!ligne.prixASaisir) {
      libelle = "Prix : ${ligne.prixUnitaire.formater()}$parKilo";
    }
    final souhaite = ligne.prixSouhaite;
    return Wrap(
      spacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        OutlinedButton(onPressed: () => _saisir(context), child: Text(libelle)),
        if (souhaite != null) Text("Souhaité : ${souhaite.formater()}$parKilo"),
      ],
    );
  }

  Future<void> _saisir(BuildContext context) async {
    final prix = await showDialog<Montant>(
      context: context,
      builder: (_) => const _DialogueDePrix(),
    );
    if (prix != null) {
      surPrix(prix);
    }
  }
}

class _DialogueDePrix extends StatefulWidget {
  const _DialogueDePrix();

  @override
  State<_DialogueDePrix> createState() => _EtatDialogueDePrix();
}

class _EtatDialogueDePrix extends State<_DialogueDePrix> {
  final TextEditingController _controleur = TextEditingController();

  @override
  void dispose() {
    _controleur.dispose();
    super.dispose();
  }

  void _valider() {
    final francs = int.tryParse(_controleur.text);
    if (francs == null || francs <= 0) {
      return;
    }
    Navigator.of(context).pop(Montant(francs));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text("Prix de vente"),
      content: TextField(
        controller: _controleur,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(9),
        ],
        decoration: const InputDecoration(suffixText: "FCFA"),
        onSubmitted: (_) => _valider(),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text("Annuler")),
        TextButton(onPressed: _valider, child: const Text("Valider")),
      ],
    );
  }
}
