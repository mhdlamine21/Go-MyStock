import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/ligne_de_stock_produit.dart";
import "package:go_mystock/fonctionnalites/catalogue/donnees/depot_de_reglages_de_vente.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/controleur_de_stock.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/saisies_de_catalogue.dart";
import "package:go_mystock/fonctionnalites/reception/domaine/services/resume_de_cout.dart";
import "package:go_mystock/noyau/composants/bandeau_erreur.dart";
import "package:go_mystock/noyau/composants/bouton_principal.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/securite/politique_de_permissions.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";
import "package:go_mystock/noyau/types/unite_de_saisie.dart";

// reception d'un seul produit : quantite + unite au choix, total paye par defaut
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
  late UniteDeSaisie _unite;
  bool _parUnite = false;
  bool _expirationObligatoire = false;
  String? _erreurDeQuantite;
  String? _erreurDeCout;
  String? _erreurDeDate;
  String? _erreurGenerale;
  bool _estEnEnvoi = false;

  @override
  void initState() {
    super.initState();
    _unite = widget.produit.unite.uniteDePrix;
    _chargerExpiration();
  }

  Future<void> _chargerExpiration() async {
    final reglage = await ref
        .read(fournisseurReglagesDeVente)
        .lire(widget.produit.declinaisonId);
    if (reglage != null && mounted) {
      setState(() => _expirationObligatoire = reglage.aDateExpiration);
    }
  }

  String _libelleExpiration() {
    if (_expirationObligatoire) {
      return "Date d'expiration (obligatoire)";
    }
    return "Date de péremption (facultatif)";
  }

  @override
  void dispose() {
    _quantite.dispose();
    _cout.dispose();
    _peremption.dispose();
    _lot.dispose();
    super.dispose();
  }

  int? _quantiteEnBase() {
    return _unite.enBase(_quantite.text);
  }

  int? _coutUnitaireCalcule() {
    final montant = SaisiesDeCatalogue.montant(_cout.text);
    if (montant == null) {
      return null;
    }
    if (_parUnite) {
      return montant.francs;
    }
    final qte = _quantiteEnBase();
    if (qte == null || qte <= 0) {
      return null;
    }
    return ResumeDeCout.coutUnitaire(
      coutTotal: montant.francs,
      quantiteEnBase: qte,
      diviseur: widget.produit.unite.diviseurDePrix,
    );
  }

  Future<void> _enregistrer() async {
    if (_estEnEnvoi) {
      return;
    }
    final produit = widget.produit;
    final unites = _quantiteEnBase();
    final coutUnitaire = _coutUnitaireCalcule();
    final texteDate = _peremption.text.trim();
    final date = SaisiesDeCatalogue.dateFrancaise(texteDate);
    setState(() {
      _erreurDeQuantite = null;
      _erreurDeCout = null;
      _erreurDeDate = null;
      _erreurGenerale = null;
      if (unites == null || unites <= 0) {
        _erreurDeQuantite = "Saisissez une quantité supérieure à 0";
      }
      if (coutUnitaire == null) {
        if (_parUnite) {
          _erreurDeCout = "Saisissez le prix d'achat par unité (0 si offert)";
        } else {
          _erreurDeCout = "Saisissez le total payé (0 si offert)";
        }
      }
      if (_expirationObligatoire && texteDate.isEmpty) {
        _erreurDeDate = "Date d'expiration obligatoire pour ce produit";
      } else if (texteDate.isNotEmpty && date == null) {
        _erreurDeDate = "Format attendu : JJ/MM/AAAA";
      }
    });
    if (_erreurDeQuantite != null || _erreurDeCout != null || _erreurDeDate != null) {
      return;
    }
    if (unites == null || coutUnitaire == null) {
      return;
    }
    setState(() => _estEnEnvoi = true);
    final message = await ref.read(fournisseurControleurDeStock.notifier).receptionner(
      produit: produit,
      quantite: Quantite(unites),
      coutUnitaire: Montant(coutUnitaire),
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
    final session = ref.watch(fournisseurSession);
    final peutVoirMarges =
        session != null && PolitiqueDePermissions.autorise(session.role, Permission.voirMarges);
    final message = _erreurGenerale;
    final uniteDePrix = produit.unite.uniteDePrix;
    final unites = UniteDeSaisie.pour(uniteDePrix.famille);
    final coutCalcule = _coutUnitaireCalcule();
    var libelleCout = "Total payé (FCFA)";
    var basculeCout = "Saisir le prix par unité";
    if (_parUnite) {
      libelleCout = "Prix d'achat par ${uniteDePrix.symbole} (FCFA)";
      basculeCout = "Saisir le total payé";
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
            if (unites.length > 1) ...[
              Wrap(
                spacing: ESPACE_8,
                children: [
                  for (final option in unites)
                    ChoiceChip(
                      label: Text(option.symbole),
                      selected: option == _unite,
                      onSelected: (_) => setState(() => _unite = option),
                    ),
                ],
              ),
              const SizedBox(height: ESPACE_8),
            ],
            TextField(
              controller: _quantite,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: "Quantité reçue (${_unite.symbole})",
                errorText: _erreurDeQuantite,
              ),
            ),
            const SizedBox(height: ESPACE_12),
            TextField(
              controller: _cout,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: libelleCout,
                errorText: _erreurDeCout,
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => setState(() {
                  _parUnite = !_parUnite;
                  _cout.clear();
                  _erreurDeCout = null;
                }),
                child: Text(basculeCout),
              ),
            ),
            if (peutVoirMarges && coutCalcule != null) ...[
              Text(
                ResumeDeCout.texte(
                  coutUnitaire: coutCalcule,
                  prixDeVente: produit.prixDeVente.francs,
                  uniteDePrix: uniteDePrix,
                ),
                style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
              ),
              const SizedBox(height: ESPACE_8),
            ],
            const SizedBox(height: ESPACE_4),
            TextField(
              controller: _peremption,
              keyboardType: TextInputType.datetime,
              decoration: InputDecoration(
                labelText: _libelleExpiration(),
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
