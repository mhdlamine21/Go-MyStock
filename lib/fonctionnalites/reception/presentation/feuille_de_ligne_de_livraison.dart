import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/ligne_de_stock_produit.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/saisies_de_catalogue.dart";
import "package:go_mystock/fonctionnalites/reception/presentation/etat_de_livraison.dart";
import "package:go_mystock/noyau/composants/bouton_principal.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";

// saisie d'une ligne du bon : rend la ligne avec Navigator.pop, ou rien si on annule
class FeuilleDeLigneDeLivraison extends ConsumerStatefulWidget {
  const FeuilleDeLigneDeLivraison({super.key, required this.produit, this.ligne});

  final LigneDeStockProduit produit;

  // presente quand on corrige une ligne deja ajoutee
  final LigneDeLivraison? ligne;

  @override
  ConsumerState<FeuilleDeLigneDeLivraison> createState() => _EtatFeuilleDeLigne();
}

class _EtatFeuilleDeLigne extends ConsumerState<FeuilleDeLigneDeLivraison> {
  late final TextEditingController _quantite;
  late final TextEditingController _cout;
  late final TextEditingController _peremption;
  late final TextEditingController _lot;
  String? _erreurDeQuantite;
  String? _erreurDeCout;
  String? _erreurDeDate;

  @override
  void initState() {
    super.initState();
    final ligne = widget.ligne;
    var quantite = "";
    var cout = "";
    var peremption = "";
    var lot = "";
    if (ligne != null) {
      quantite = SaisiesDeCatalogue.texteDeQuantite(ligne.quantite.unites, widget.produit.unite);
      cout = ligne.coutUnitaire.francs.toString();
      peremption = ligne.datePeremption?.formaterFrancais() ?? "";
      lot = ligne.numeroDeLot ?? "";
    }
    _quantite = TextEditingController(text: quantite);
    _cout = TextEditingController(text: cout);
    _peremption = TextEditingController(text: peremption);
    _lot = TextEditingController(text: lot);
  }

  @override
  void dispose() {
    _quantite.dispose();
    _cout.dispose();
    _peremption.dispose();
    _lot.dispose();
    super.dispose();
  }

  void _valider() {
    final produit = widget.produit;
    final quantite = SaisiesDeCatalogue.quantite(_quantite.text, produit.unite);
    final cout = SaisiesDeCatalogue.montant(_cout.text);
    final texteDate = _peremption.text.trim();
    final date = SaisiesDeCatalogue.dateFrancaise(texteDate);
    final aujourdhui = ref.read(fournisseurHorloge).aujourdhui();
    String? erreurDeQuantite;
    String? erreurDeCout;
    String? erreurDeDate;
    if (quantite == null || !quantite.estPositive) {
      erreurDeQuantite = "Saisissez une quantité supérieure à 0";
    }
    if (cout == null) {
      erreurDeCout = "Saisissez le prix d'achat (0 si offert)";
    }
    if (texteDate.isNotEmpty && date == null) {
      erreurDeDate = "Format attendu : JJ/MM/AAAA";
    } else if (date != null && date.estAvant(aujourdhui)) {
      erreurDeDate = "Cette date est déjà dépassée";
    }
    setState(() {
      _erreurDeQuantite = erreurDeQuantite;
      _erreurDeCout = erreurDeCout;
      _erreurDeDate = erreurDeDate;
    });
    if (erreurDeQuantite != null || erreurDeCout != null || erreurDeDate != null) {
      return;
    }
    String? numeroDeLot = _lot.text.trim();
    if (numeroDeLot.isEmpty) {
      numeroDeLot = null;
    }
    Navigator.of(context).pop(
      LigneDeLivraison(
        produit: produit,
        quantite: quantite!,
        coutUnitaire: cout!,
        datePeremption: date,
        numeroDeLot: numeroDeLot,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    final produit = widget.produit;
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
            Text(produit.libelle, style: JetonsTypographie.titre2.copyWith(color: jetons.texte)),
            const SizedBox(height: ESPACE_16),
            TextField(
              controller: _quantite,
              autofocus: true,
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
            BoutonPrincipal(libelle: "Valider la ligne", auClic: _valider),
          ],
        ),
      ),
    );
  }
}
