import "package:flutter/material.dart";
import "package:flutter/services.dart";

import "package:go_mystock/fonctionnalites/ventes/domaine/entites/remise.dart";
import "package:go_mystock/noyau/composants/bouton_principal.dart";
import "package:go_mystock/noyau/constantes.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";
import "package:go_mystock/noyau/types/montant.dart";

enum ModeDeRemise { pourcentage, montant }

abstract final class RemisesRapides {
  static const List<int> POURCENTAGES = [5, 10, 15, 20];
}

// la feuille rend un choix, ou null si on la ferme sans rien decider
class ChoixDeRemise {
  const ChoixDeRemise(this.remise);

  // null : retirer la remise
  final Remise? remise;
}

class FeuilleDeRemise extends StatefulWidget {
  const FeuilleDeRemise({super.key, required this.sousTotal, this.remiseActuelle});

  final Montant sousTotal;
  final Remise? remiseActuelle;

  @override
  State<FeuilleDeRemise> createState() => _EtatFeuilleDeRemise();
}

class _EtatFeuilleDeRemise extends State<FeuilleDeRemise> {
  final TextEditingController _saisie = TextEditingController();
  ModeDeRemise _mode = ModeDeRemise.pourcentage;
  String? _erreur;

  @override
  void initState() {
    super.initState();
    final actuelle = widget.remiseActuelle;
    if (actuelle is RemiseEnPourcentage) {
      _saisie.text = actuelle.pourcentage.toString();
    }
    if (actuelle is RemiseEnMontant) {
      _mode = ModeDeRemise.montant;
      _saisie.text = actuelle.montant.francs.toString();
    }
  }

  @override
  void dispose() {
    _saisie.dispose();
    super.dispose();
  }

  void _changerDeMode(ModeDeRemise mode) {
    setState(() {
      _mode = mode;
      _erreur = null;
      _saisie.clear();
    });
  }

  void _valider() {
    final valeur = int.tryParse(_saisie.text.trim());
    if (valeur == null || valeur <= 0) {
      setState(() => _erreur = "Saisissez un nombre supérieur à zéro");
      return;
    }
    if (_mode == ModeDeRemise.pourcentage) {
      if (valeur > POURCENTAGE_MAXIMUM) {
        setState(() => _erreur = "Le pourcentage ne peut pas dépasser 100");
        return;
      }
      Navigator.of(context).pop(ChoixDeRemise(RemiseEnPourcentage(valeur)));
      return;
    }
    if (valeur > widget.sousTotal.francs) {
      setState(() => _erreur = "La remise dépasse le total de la vente");
      return;
    }
    Navigator.of(context).pop(ChoixDeRemise(RemiseEnMontant(Montant(valeur))));
  }

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    final estPourcentage = _mode == ModeDeRemise.pourcentage;
    var suffixe = DEVISE_SYMBOLE;
    var libelle = "Montant de la remise";
    if (estPourcentage) {
      suffixe = "%";
      libelle = "Pourcentage de remise";
    }
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.only(
          left: ESPACE_16,
          right: ESPACE_16,
          top: ESPACE_8,
          bottom: ESPACE_16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text("Remise", style: JetonsTypographie.titre2.copyWith(color: jetons.texte)),
            Text(
              "Total avant remise : ${widget.sousTotal.formater()}",
              style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
            ),
            const SizedBox(height: ESPACE_16),
            Wrap(
              spacing: ESPACE_8,
              runSpacing: ESPACE_8,
              children: [
                ChoiceChip(
                  label: const Text("En pourcentage"),
                  selected: estPourcentage,
                  onSelected: (_) => _changerDeMode(ModeDeRemise.pourcentage),
                ),
                ChoiceChip(
                  label: const Text("En francs"),
                  selected: !estPourcentage,
                  onSelected: (_) => _changerDeMode(ModeDeRemise.montant),
                ),
              ],
            ),
            if (estPourcentage) ...[
              const SizedBox(height: ESPACE_12),
              Wrap(
                spacing: ESPACE_8,
                runSpacing: ESPACE_8,
                children: [
                  for (final pourcentage in RemisesRapides.POURCENTAGES)
                    ActionChip(
                      label: Text("$pourcentage %"),
                      onPressed: () => setState(() => _saisie.text = pourcentage.toString()),
                    ),
                ],
              ),
            ],
            const SizedBox(height: ESPACE_12),
            TextField(
              controller: _saisie,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: libelle,
                suffixText: suffixe,
                errorText: _erreur,
              ),
              onChanged: (_) => setState(() => _erreur = null),
            ),
            const SizedBox(height: ESPACE_16),
            BoutonPrincipal(libelle: "Appliquer la remise", auClic: _valider),
            if (widget.remiseActuelle != null) ...[
              const SizedBox(height: ESPACE_8),
              TextButton(
                onPressed: () => Navigator.of(context).pop(const ChoixDeRemise(null)),
                child: const Text("Retirer la remise"),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
