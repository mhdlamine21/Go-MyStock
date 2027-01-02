import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/catalogue/presentation/formatage_de_stock.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/saisies_de_catalogue.dart";
import "package:go_mystock/fonctionnalites/inventaire/domaine/entites/inventaire_programme.dart";
import "package:go_mystock/fonctionnalites/inventaire/donnees/depot_d_inventaires_local.dart";
import "package:go_mystock/noyau/composants/bouton_principal.dart";
import "package:go_mystock/noyau/composants/etat_vide.dart";
import "package:go_mystock/noyau/composants/nom_icone.dart";
import "package:go_mystock/noyau/composants/pastille_statut.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";
import "package:go_mystock/noyau/types/quantite.dart";

// comptage par produit/lot : cocher « Conforme » ou saisir la quantite trouvee
// ne modifie jamais le stock : seul le gerant valide la correction ensuite
class EcranDeComptage extends ConsumerStatefulWidget {
  const EcranDeComptage({super.key, this.planningId, this.titre = "Vérification du stock"});

  final String? planningId;
  final String titre;

  @override
  ConsumerState<EcranDeComptage> createState() => _EtatEcranDeComptage();
}

class _EtatEcranDeComptage extends ConsumerState<EcranDeComptage> {
  List<LotACompter> _lots = const [];
  final Map<String, bool> _conformes = {};
  final Map<String, TextEditingController> _controleurs = {};
  bool _chargement = true;
  bool _envoi = false;
  String? _erreur;

  @override
  void initState() {
    super.initState();
    Future.microtask(_charger);
  }

  @override
  void dispose() {
    for (final c in _controleurs.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _charger() async {
    final session = ref.read(fournisseurSession);
    if (session == null) {
      return;
    }
    final depot = DepotDInventairesLocal(
      ref.read(fournisseurBaseLocale),
      ref.read(fournisseurHorloge),
      ref.read(fournisseurGenerateurDIdentifiants),
    );
    final lots = await depot.lotsACompter(session.boutiqueId);
    if (!mounted) {
      return;
    }
    for (final lot in lots) {
      _conformes[lot.lotId] = true;
      _controleurs[lot.lotId] = TextEditingController(
        text: SaisiesDeCatalogue.texteDeQuantite(lot.attendu, lot.unite),
      );
    }
    setState(() {
      _lots = lots;
      _chargement = false;
    });
  }

  int? _trouvePour(LotACompter lot) {
    if (_conformes[lot.lotId] == true) {
      return lot.attendu;
    }
    final texte = _controleurs[lot.lotId]?.text.trim() ?? "";
    if (RegExp(r"^0+$").hasMatch(texte)) {
      return 0;
    }
    final quantite = SaisiesDeCatalogue.quantite(texte, lot.unite);
    return quantite?.unites;
  }

  Future<void> _envoyer() async {
    final session = ref.read(fournisseurSession);
    if (session == null || _envoi || _lots.isEmpty) {
      return;
    }
    final saisies = <SaisieDeVerification>[];
    for (final lot in _lots) {
      final trouve = _trouvePour(lot);
      if (trouve == null || trouve < 0) {
        setState(() => _erreur = "Vérifiez la quantité saisie pour « ${lot.produit} ».");
        return;
      }
      saisies.add(
        SaisieDeVerification(
          declinaisonId: lot.declinaisonId,
          lotId: lot.lotId,
          attendu: lot.attendu,
          trouve: trouve,
          conforme: _conformes[lot.lotId] == true || trouve == lot.attendu,
        ),
      );
    }
    setState(() {
      _envoi = true;
      _erreur = null;
    });
    final depot = DepotDInventairesLocal(
      ref.read(fournisseurBaseLocale),
      ref.read(fournisseurHorloge),
      ref.read(fournisseurGenerateurDIdentifiants),
    );
    await depot.soumettreComptage(
      boutiqueId: session.boutiqueId,
      utilisateurId: session.utilisateurId,
      planningId: widget.planningId,
      lignes: saisies,
    );
    if (!mounted) {
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    return Scaffold(
      appBar: AppBar(title: Text(widget.titre)),
      body: SafeArea(child: _corps(jetons)),
    );
  }

  Widget _corps(JetonsCouleurs jetons) {
    if (_chargement) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_lots.isEmpty) {
      return const EtatVide(
        icone: NomIcone.inventaire,
        titre: "Aucun lot à vérifier",
        message: "Réceptionnez d'abord des produits.",
      );
    }
    return ListView(
      padding: const EdgeInsets.all(ESPACE_16),
      children: [
        for (final lot in _lots) ...[
          _carteLot(lot, jetons),
          const SizedBox(height: ESPACE_8),
        ],
        if (_erreur != null) ...[
          const SizedBox(height: ESPACE_8),
          Text(_erreur!, style: TextStyle(color: jetons.erreur)),
        ],
        const SizedBox(height: ESPACE_16),
        BoutonPrincipal(
          libelle: "Envoyer",
          icone: NomIcone.valider,
          estEnChargement: _envoi,
          auClic: _envoyer,
        ),
      ],
    );
  }

  Widget _carteLot(LotACompter lot, JetonsCouleurs jetons) {
    final conforme = _conformes[lot.lotId] == true;
    final attenduTexte = FormatageDeStock.quantite(Quantite(lot.attendu), lot.unite);
    final trouve = _trouvePour(lot);
    Widget? badgeEcart;
    if (trouve != null && trouve < lot.attendu) {
      badgeEcart = const PastilleStatut(texte: "Manquant", type: TypeDePastille.erreur);
    } else if (trouve != null && trouve > lot.attendu) {
      badgeEcart = const PastilleStatut(texte: "En trop", type: TypeDePastille.avertissement);
    }
    return Container(
      padding: const EdgeInsets.all(ESPACE_12),
      decoration: BoxDecoration(
        color: jetons.surface,
        borderRadius: BorderRadius.circular(RAYON_CARTE),
        border: Border.all(color: jetons.bordure),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lot.produit,
                      style: JetonsTypographie.titre3.copyWith(color: jetons.texte),
                    ),
                    Text(
                      "Lot ${lot.numeroDeLot} · Attendu : $attenduTexte",
                      style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
                    ),
                  ],
                ),
              ),
              if (badgeEcart != null) badgeEcart,
            ],
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text("Conforme"),
            value: conforme,
            onChanged: (valeur) {
              setState(() {
                final coche = valeur ?? false;
                _conformes[lot.lotId] = coche;
                if (coche) {
                  _controleurs[lot.lotId]!.text =
                      SaisiesDeCatalogue.texteDeQuantite(lot.attendu, lot.unite);
                }
              });
            },
          ),
          if (!conforme)
            TextField(
              controller: _controleurs[lot.lotId],
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) => setState(() => _erreur = null),
              decoration: InputDecoration(
                labelText: "Quantité trouvée (${lot.unite.uniteDePrix.symbole})",
              ),
            ),
        ],
      ),
    );
  }
}
