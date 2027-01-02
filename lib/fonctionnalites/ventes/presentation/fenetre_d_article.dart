import "package:flutter/material.dart";
import "package:flutter/services.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/conditionnement.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/formatage_de_stock.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/ligne_de_panier.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";
import "package:go_mystock/noyau/types/unite_de_saisie.dart";

class SaisieDArticle {
  const SaisieDArticle({required this.quantite, required this.prix, this.total});

  final Quantite quantite;

  // prix a l'unite de reference ; total renseigne si le vendeur a tape le montant
  final Montant prix;
  final Montant? total;
}

class FenetreDArticle extends StatefulWidget {
  const FenetreDArticle({
    super.key,
    required this.ligne,
    this.stockDisponible,
    this.peutDepasserStock = true,
    this.conditionnements = const [],
  });

  final LigneDePanier ligne;
  final int? stockDisponible;
  final bool peutDepasserStock;
  final List<Conditionnement> conditionnements;

  @override
  State<FenetreDArticle> createState() => _EtatFenetreDArticle();
}

class _EtatFenetreDArticle extends State<FenetreDArticle> {
  final _quantite = TextEditingController();
  final _montant = TextEditingController();
  late UniteDeSaisie _unite;
  Conditionnement? _conditionnement;
  bool _parUnite = false;
  bool _quantiteModifiee = false;
  String? _erreur;

  UniteDeSaisie get _reference => widget.ligne.uniteDeBase.uniteDePrix;
  UniteDeSaisie get _prixPour => widget.ligne.reglage?.unitePrix ?? _reference;

  @override
  void initState() {
    super.initState();
    final ligne = widget.ligne;
    _unite = _reference;
    final permises = ligne.reglage?.unites ?? [];
    if (permises.isNotEmpty && !permises.contains(_reference)) {
      _unite = permises.first;
    }
    if (_unite != _reference &&
        ligne.prixASaisir &&
        ligne.quantite.unites == ligne.diviseurDePrix) {
      _quantite.text = "1";
    } else {
      _quantite.text = _enTexte(ligne.quantite.unites, _unite);
    }
    // le prix n'est jamais propose : seul un montant deja tape revient
    final total = ligne.totalConvenu;
    if (total != null) {
      _montant.text = "${total.francs}";
    } else if (!ligne.prixASaisir) {
      _parUnite = true;
      _montant.text = "${_reference.convertirPrix(ligne.prixUnitaire.francs, _prixPour) ?? ""}";
    }
  }

  @override
  void dispose() {
    _quantite.dispose();
    _montant.dispose();
    super.dispose();
  }

  String _enTexte(int base, UniteDeSaisie unite) {
    var texte = (base / unite.facteur).toStringAsFixed(6);
    texte = texte.replaceAll(RegExp(r"0+$"), "").replaceAll(RegExp(r"\.$"), "");
    return texte.replaceAll(".", ",");
  }

  void _changerUnite(UniteDeSaisie unite) {
    setState(() {
      final base = _unite.enBase(_quantite.text);
      if (!_quantiteModifiee && base != null) {
        _quantite.text = _enTexte(base, unite);
      }
      _unite = unite;
      _erreur = null;
    });
  }

  int? _unitesSaisies() {
    final cond = _conditionnement;
    if (cond != null) {
      final nombre = int.tryParse(_quantite.text.trim());
      if (nombre == null || nombre <= 0) {
        return null;
      }
      return cond.versUnitesDeBase(nombre);
    }
    return _unite.enBase(_quantite.text);
  }

  SaisieDArticle? get _saisie {
    final unites = _unitesSaisies();
    final francs = int.tryParse(_montant.text);
    if (unites == null || francs == null || francs <= 0) {
      return null;
    }
    final quantite = Quantite(unites);
    final diviseur = widget.ligne.diviseurDePrix;
    if (_parUnite) {
      final prix = _prixPour.convertirPrix(francs, _reference);
      if (prix == null || prix <= 0) {
        return null;
      }
      return SaisieDArticle(quantite: quantite, prix: Montant(prix));
    }
    final total = Montant(francs);
    final prix = total.fois(diviseur, diviseur: unites);
    if (!prix.estPositif) {
      return null;
    }
    return SaisieDArticle(quantite: quantite, prix: prix, total: total);
  }

  String get _resume {
    final saisie = _saisie;
    if (saisie == null) {
      return "-";
    }
    final total =
        saisie.total ??
        saisie.prix.fois(saisie.quantite.unites, diviseur: widget.ligne.diviseurDePrix);
    if (widget.ligne.diviseurDePrix == 1) {
      return "Total : ${total.formater()}\nsoit ${saisie.prix.formater()} la pièce";
    }
    return "Total : ${total.formater()}\nsoit ${saisie.prix.formater()} par ${_reference.symbole}";
  }

  void _ajusterQuantite(int delta) {
    final propre = _quantite.text.trim().replaceAll(",", ".");
    final actuelle = double.tryParse(propre) ?? 1;
    var suivante = actuelle + delta;
    if (suivante < 1) {
      suivante = 1;
    }
    setState(() {
      if (suivante == suivante.roundToDouble()) {
        _quantite.text = "${suivante.toInt()}";
      } else {
        _quantite.text = suivante.toStringAsFixed(1).replaceAll(".", ",");
      }
      _quantiteModifiee = true;
      _majPrixEmballage();
      _erreur = null;
    });
  }

  void _majPrixEmballage() {
    final cond = _conditionnement;
    if (cond == null || cond.prixDeVente == null || cond.prixDeVente! <= 0 || _parUnite) {
      return;
    }
    final nombre = int.tryParse(_quantite.text.trim());
    if (nombre != null && nombre > 0) {
      _montant.text = "${cond.prixDeVente! * nombre}";
    }
  }

  void _valider() {
    final saisie = _saisie;
    if (saisie == null) {
      setState(() => _erreur = "Vérifiez la quantité et le prix");
      return;
    }
    final disponible = widget.stockDisponible;
    if (disponible != null &&
        !widget.peutDepasserStock &&
        saisie.quantite.unites > disponible) {
      final reste = FormatageDeStock.quantite(Quantite(disponible), widget.ligne.uniteDeBase);
      setState(() => _erreur = "Il reste $reste");
      return;
    }
    Navigator.of(context).pop(saisie);
  }

  @override
  Widget build(BuildContext context) {
    final ligne = widget.ligne;
    final unites = ligne.reglage?.unites ?? UniteDeSaisie.pour(_reference.famille);
    final souhaite = ligne.prixSouhaite;
    final souhaiterQuantite = _unitesSaisies();
    final quantite = souhaiterQuantite;
    var libelleQuantite = "Quantité (${_unite.symbole})";
    if (_conditionnement != null) {
      libelleQuantite =
          "Nombre de ${_conditionnement!.nom} (${_conditionnement!.libelleComplet(ligne.uniteDeBase)})";
    }
    var libelle = "Le client paie (FCFA)";
    var bascule = "Taper le prix pour 1 ${_prixPour.symbole}";
    if (_parUnite) {
      libelle = "Prix pour 1 ${_prixPour.symbole} (FCFA)";
      bascule = "Taper ce que le client paie";
    }
    return AlertDialog(
      title: Text(ligne.libelle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (unites.length > 1 || widget.conditionnements.isNotEmpty)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final cond in widget.conditionnements)
                    ChoiceChip(
                      label: Text("1 ${cond.nom}"),
                      selected: _conditionnement?.id == cond.id,
                      onSelected: (_) => setState(() {
                        _conditionnement = cond;
                        _quantite.text = "1";
                        _parUnite = false;
                        // utilise le prix propre de l'emballage s'il est defini
                        if (cond.prixDeVente != null && cond.prixDeVente! > 0) {
                          _montant.text = "${cond.prixDeVente}";
                        }
                        _erreur = null;
                      }),
                    ),
                  for (final unite in unites)
                    ChoiceChip(
                      label: Text("1 ${unite.symbole}"),
                      selected: _conditionnement == null && unite == _unite,
                      onSelected: (_) {
                        _conditionnement = null;
                        _changerUnite(unite);
                      },
                    ),
                ],
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                IconButton.outlined(
                  tooltip: "Diminuer",
                  onPressed: () => _ajusterQuantite(-1),
                  icon: const Icon(Icons.remove),
                ),
                Expanded(
                  child: TextField(
                    key: const Key("champ_quantite"),
                    controller: _quantite,
                    textAlign: TextAlign.center,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(labelText: libelleQuantite),
                    onChanged: (_) => setState(() {
                      _quantiteModifiee = true;
                      _majPrixEmballage();
                    }),
                  ),
                ),
                IconButton.outlined(
                  tooltip: "Augmenter",
                  onPressed: () => _ajusterQuantite(1),
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            TextField(
              key: const Key("champ_prix"),
              controller: _montant,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(9),
              ],
              decoration: InputDecoration(labelText: libelle),
              onChanged: (_) => setState(() => _erreur = null),
              onSubmitted: (_) => _valider(),
            ),
            TextButton(
              onPressed: () => setState(() {
                _parUnite = !_parUnite;
                _montant.clear();
              }),
              child: Text(bascule),
            ),
            if (souhaite != null && quantite != null)
              Text(
                "Souhaité : ${souhaite.fois(quantite, diviseur: ligne.diviseurDePrix).formater()}",
              ),
            if (widget.stockDisponible != null) ...[
              const SizedBox(height: 4),
              Text(
                "Stock disponible : ${FormatageDeStock.quantite(Quantite(widget.stockDisponible!), ligne.uniteDeBase)}",
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 12),
            Text(_resume, style: Theme.of(context).textTheme.titleMedium),
            if (_erreur != null) Text(_erreur!, style: const TextStyle(color: Colors.red)),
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
