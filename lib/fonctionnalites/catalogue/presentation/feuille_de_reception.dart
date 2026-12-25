import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/ligne_de_stock_produit.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/controleur_de_stock.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/saisies_de_catalogue.dart";
import "package:go_mystock/noyau/composants/bandeau_erreur.dart";
import "package:go_mystock/noyau/composants/bouton_principal.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";

// reception d'un seul produit : le cas courant d'un livreur qui depose une caisse
class FeuilleDeReception extends ConsumerStatefulWidget {
  const FeuilleDeReception({super.key, required this.produit});

  final LigneDeStockProduit produit;

  @override
  ConsumerState<FeuilleDeReception> createState() => _EtatFeuilleDeReception();
}

class _EtatFeuilleDeReception extends ConsumerState<FeuilleDeReception> {
  final TextEditingController _quantite = TextEditingController();
  final TextEditingController _cout = TextEditingController();
  final TextEditingController _peremption = TextEditingController();
  final TextEditingController _lot = TextEditingController();
  String? _erreurDeQuantite;
  String? _erreurDeCout;
  String? _erreurDeDate;
  String? _erreurGenerale;
  bool _estEnEnvoi = false;

  @override
  void dispose() {
    _quantite.dispose();
    _cout.dispose();
    _peremption.dispose();
    _lot.dispose();
    super.dispose();
  }

  Future<void> _enregistrer() async {
    if (_estEnEnvoi) {
      return;
    }
    final produit = widget.produit;
    final quantite = SaisiesDeCatalogue.quantite(_quantite.text, produit.unite);
    final cout = SaisiesDeCatalogue.montant(_cout.text);
    final texteDate = _peremption.text.trim();
    final date = SaisiesDeCatalogue.dateFrancaise(texteDate);
    setState(() {
      _erreurDeQuantite = null;
      _erreurDeCout = null;
      _erreurDeDate = null;
      _erreurGenerale = null;
      if (quantite == null || !quantite.estPositive) {
        _erreurDeQuantite = "Saisissez une quantité supérieure à 0";
      }
      if (cout == null) {
        _erreurDeCout = "Saisissez le prix d'achat (0 si offert)";
      }
      if (texteDate.isNotEmpty && date == null) {
        _erreurDeDate = "Format attendu : JJ/MM/AAAA";
      }
    });
    if (_erreurDeQuantite != null || _erreurDeCout != null || _erreurDeDate != null) {
      return;
    }
    setState(() => _estEnEnvoi = true);
    final message = await ref.read(fournisseurControleurDeStock.notifier).receptionner(
      produit: produit,
      quantite: quantite!,
      coutUnitaire: cout!,
      datePeremption: date,
      numeroDeLot: _lot.text,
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
    var prixPar = "par pièce";
    if (produit.unite == UniteDeBase.gramme) {
      unite = "kilos";
      prixPar = "par kilo";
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
              "Réceptionner",
              style: JetonsTypographie.titre2.copyWith(color: jetons.texte),
            ),
            Text(
              produit.libelle,
              style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
            ),
            const SizedBox(height: ESPACE_16),
            TextField(
              controller: _quantite,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: "Quantité reçue ($unite)",
                errorText: _erreurDeQuantite,
              ),
            ),
            const SizedBox(height: ESPACE_12),
            TextField(
              controller: _cout,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: "Prix d'achat $prixPar (FCFA)",
                errorText: _erreurDeCout,
              ),
            ),
            const SizedBox(height: ESPACE_12),
            TextField(
              controller: _peremption,
              keyboardType: TextInputType.datetime,
              decoration: InputDecoration(
                labelText: "Date de péremption (facultatif)",
                hintText: "JJ/MM/AAAA",
                errorText: _erreurDeDate,
              ),
            ),
            const SizedBox(height: ESPACE_12),
            TextField(
              controller: _lot,
              decoration: const InputDecoration(labelText: "Numéro de lot (facultatif)"),
            ),
            const SizedBox(height: ESPACE_16),
            if (message != null) ...[
              BandeauErreur(message: message),
              const SizedBox(height: ESPACE_12),
            ],
            BoutonPrincipal(
              libelle: "Enregistrer la réception",
              estEnChargement: _estEnEnvoi,
              auClic: _enregistrer,
            ),
          ],
        ),
      ),
    );
  }
}
