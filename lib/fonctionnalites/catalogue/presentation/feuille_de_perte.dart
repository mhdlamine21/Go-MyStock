import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/ligne_de_stock_produit.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/controleur_de_stock.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/saisies_de_catalogue.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/noyau/composants/bandeau_erreur.dart";
import "package:go_mystock/noyau/composants/bouton_principal.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";

// motifs proposes en un clic : un rapport par motif n'a de valeur que si les mots sont les memes
abstract final class MotifsDePerte {
  static const String AUTRE = "Autre";

  static List<String> pour(TypeDeMouvement type) {
    switch (type) {
      case TypeDeMouvement.casse:
        return const ["Cassé", "Abîmé", AUTRE];
      case TypeDeMouvement.don:
        return const ["Don", "Échantillon", AUTRE];
      default:
        return const ["Périmé", "Vol", AUTRE];
    }
  }

  static String libelleDuType(TypeDeMouvement type) {
    switch (type) {
      case TypeDeMouvement.casse:
        return "Casse";
      case TypeDeMouvement.don:
        return "Don";
      default:
        return "Perte";
    }
  }
}

class FeuilleDePerte extends ConsumerStatefulWidget {
  const FeuilleDePerte({super.key, required this.produit});

  final LigneDeStockProduit produit;

  @override
  ConsumerState<FeuilleDePerte> createState() => _EtatFeuilleDePerte();
}

class _EtatFeuilleDePerte extends ConsumerState<FeuilleDePerte> {
  static const List<TypeDeMouvement> _TYPES = [
    TypeDeMouvement.perte,
    TypeDeMouvement.casse,
    TypeDeMouvement.don,
  ];

  final TextEditingController _quantite = TextEditingController();
  final TextEditingController _motifLibre = TextEditingController();
  TypeDeMouvement _type = TypeDeMouvement.perte;
  String _motifChoisi = "Périmé";
  String? _erreurDeQuantite;
  String? _erreurDeMotif;
  String? _erreurGenerale;
  bool _estEnEnvoi = false;

  @override
  void dispose() {
    _quantite.dispose();
    _motifLibre.dispose();
    super.dispose();
  }

  void _changerDeType(TypeDeMouvement type) {
    setState(() {
      _type = type;
      _motifChoisi = MotifsDePerte.pour(type).first;
      _erreurDeMotif = null;
    });
  }

  String get _motifFinal {
    if (_motifChoisi == MotifsDePerte.AUTRE) {
      return _motifLibre.text.trim();
    }
    return _motifChoisi;
  }

  Future<void> _enregistrer() async {
    if (_estEnEnvoi) {
      return;
    }
    final produit = widget.produit;
    final quantite = SaisiesDeCatalogue.quantite(_quantite.text, produit.unite);
    final motif = _motifFinal;
    setState(() {
      _erreurDeQuantite = null;
      _erreurDeMotif = null;
      _erreurGenerale = null;
      if (quantite == null || !quantite.estPositive) {
        _erreurDeQuantite = "Saisissez une quantité supérieure à 0";
      }
      if (motif.isEmpty) {
        _erreurDeMotif = "Précisez le motif";
      }
    });
    if (_erreurDeQuantite != null || _erreurDeMotif != null) {
      return;
    }
    setState(() => _estEnEnvoi = true);
    final message = await ref.read(fournisseurControleurDeStock.notifier).declarerPerte(
      produit: produit,
      quantite: quantite!,
      type: _type,
      motif: motif,
    );
    if (!mounted) {
      return;
    }
    if (message == null) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _estEnEnvoi = false;
      _erreurGenerale = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    final produit = widget.produit;
    final message = _erreurGenerale;
    var unite = "pièces";
    if (produit.unite == UniteDeBase.gramme) {
      unite = "kilos";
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
            Text(
              "Déclarer une sortie",
              style: JetonsTypographie.titre2.copyWith(color: jetons.texte),
            ),
            Text(
              produit.libelle,
              style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
            ),
            const SizedBox(height: ESPACE_16),
            SegmentedButton<TypeDeMouvement>(
              segments: [
                for (final type in _TYPES)
                  ButtonSegment(value: type, label: Text(MotifsDePerte.libelleDuType(type))),
              ],
              selected: {_type},
              onSelectionChanged: (choix) => _changerDeType(choix.first),
            ),
            const SizedBox(height: ESPACE_12),
            TextField(
              controller: _quantite,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: "Quantité sortie ($unite)",
                errorText: _erreurDeQuantite,
              ),
            ),
            const SizedBox(height: ESPACE_12),
            Wrap(
              spacing: ESPACE_8,
              runSpacing: ESPACE_8,
              children: [
                for (final motif in MotifsDePerte.pour(_type))
                  ChoiceChip(
                    label: Text(motif),
                    selected: motif == _motifChoisi,
                    onSelected: (_) => setState(() => _motifChoisi = motif),
                  ),
              ],
            ),
            if (_motifChoisi == MotifsDePerte.AUTRE) ...[
              const SizedBox(height: ESPACE_12),
              TextField(
                controller: _motifLibre,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(labelText: "Motif", errorText: _erreurDeMotif),
              ),
            ],
            const SizedBox(height: ESPACE_16),
            if (message != null) ...[
              BandeauErreur(message: message),
              const SizedBox(height: ESPACE_12),
            ],
            BoutonPrincipal(
              libelle: "Enregistrer la sortie",
              estEnChargement: _estEnEnvoi,
              auClic: _enregistrer,
            ),
          ],
        ),
      ),
    );
  }
}
