import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/ligne_de_stock_produit.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/controleur_de_stock.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/formatage_de_stock.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/saisies_de_catalogue.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/lot.dart";
import "package:go_mystock/noyau/composants/bandeau_erreur.dart";
import "package:go_mystock/noyau/composants/bouton_principal.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";
import "package:go_mystock/noyau/types/quantite.dart";

// compte un produit lot par lot : un champ vide veut dire « pas compte », jamais « zero »
class FeuilleDInventaire extends ConsumerStatefulWidget {
  const FeuilleDInventaire({super.key, required this.produit});

  final LigneDeStockProduit produit;

  @override
  ConsumerState<FeuilleDInventaire> createState() => _EtatFeuilleDInventaire();
}

class _EtatFeuilleDInventaire extends ConsumerState<FeuilleDInventaire> {
  final Map<String, TextEditingController> _champs = {};
  List<LotDisponible>? _lots;
  String? _erreurGenerale;
  bool _estEnEnvoi = false;
  final Set<String> _lotsEnErreur = {};

  @override
  void initState() {
    super.initState();
    _chargerLesLots();
  }

  @override
  void dispose() {
    for (final champ in _champs.values) {
      champ.dispose();
    }
    super.dispose();
  }

  Future<void> _chargerLesLots() async {
    final lots = await ref
        .read(fournisseurControleurDeStock.notifier)
        .lotsDuProduit(widget.produit.declinaisonId);
    if (!mounted) {
      return;
    }
    setState(() {
      for (final lot in lots) {
        _champs[lot.lot.id] = TextEditingController();
      }
      _lots = lots;
    });
  }

  Future<void> _enregistrer() async {
    if (_estEnEnvoi) {
      return;
    }
    final comptages = <String, Quantite>{};
    final enErreur = <String>{};
    for (final entree in _champs.entries) {
      final texte = entree.value.text.trim();
      if (texte.isEmpty) {
        continue;
      }
      final quantite = SaisiesDeCatalogue.quantite(texte, widget.produit.unite);
      if (quantite == null) {
        enErreur.add(entree.key);
      } else {
        comptages[entree.key] = quantite;
      }
    }
    setState(() {
      _lotsEnErreur
        ..clear()
        ..addAll(enErreur);
      _erreurGenerale = null;
      if (enErreur.isEmpty && comptages.isEmpty) {
        _erreurGenerale = "Saisissez au moins une quantité comptée.";
      }
    });
    if (enErreur.isNotEmpty || comptages.isEmpty) {
      return;
    }
    setState(() => _estEnEnvoi = true);
    final message = await ref.read(fournisseurControleurDeStock.notifier).enregistrerInventaire(
      produit: widget.produit,
      comptages: comptages,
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
            Text("Compter le stock", style: JetonsTypographie.titre2.copyWith(color: jetons.texte)),
            Text(
              produit.libelle,
              style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
            ),
            const SizedBox(height: ESPACE_16),
            ..._contenuDesLots(),
            const SizedBox(height: ESPACE_16),
            if (message != null) ...[
              BandeauErreur(message: message),
              const SizedBox(height: ESPACE_12),
            ],
            BoutonPrincipal(
              libelle: "Enregistrer le comptage",
              estEnChargement: _estEnEnvoi,
              auClic: _peutEnregistrer(),
            ),
          ],
        ),
      ),
    );
  }

  VoidCallback? _peutEnregistrer() {
    final lots = _lots;
    if (lots == null || lots.isEmpty) {
      return null;
    }
    return _enregistrer;
  }

  List<Widget> _contenuDesLots() {
    final lots = _lots;
    if (lots == null) {
      return const [Center(child: CircularProgressIndicator())];
    }
    if (lots.isEmpty) {
      return [
        Text(
          "Aucun lot en stock à compter. Réceptionnez d'abord de la marchandise.",
          style: JetonsTypographie.corps.copyWith(color: context.jetons.texteDoux),
        ),
      ];
    }
    final unite = widget.produit.unite;
    return [
      for (final lotDisponible in lots)
        Padding(
          padding: const EdgeInsets.only(bottom: ESPACE_12),
          child: TextField(
            controller: _champs[lotDisponible.lot.id],
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: _etiquetteDuLot(lotDisponible),
              helperText: "Prévu : ${FormatageDeStock.quantite(lotDisponible.stock, unite)}",
              errorText: _texteDErreur(lotDisponible.lot.id),
            ),
          ),
        ),
    ];
  }

  String? _texteDErreur(String lotId) {
    if (_lotsEnErreur.contains(lotId)) {
      return "Saisissez un nombre valide";
    }
    return null;
  }

  String _etiquetteDuLot(LotDisponible lotDisponible) {
    final date = lotDisponible.lot.datePeremption;
    if (date == null) {
      return "Lot ${lotDisponible.lot.numeroDeLot}";
    }
    return "Lot ${lotDisponible.lot.numeroDeLot}, périme le ${date.formaterFrancais()}";
  }
}
