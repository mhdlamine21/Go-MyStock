import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/authentification/domaine/entites/utilisateur.dart";
import "package:go_mystock/fonctionnalites/ventes/presentation/controleur_de_caisse.dart";
import "package:go_mystock/noyau/composants/avatar_utilisateur.dart";
import "package:go_mystock/noyau/composants/bandeau_erreur.dart";
import "package:go_mystock/noyau/composants/bouton_principal.dart";
import "package:go_mystock/noyau/constantes.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";

// un gerant choisit son nom et saisit son code, la vente s'enregistre ensuite
class FeuilleDApprobationDeRemise extends ConsumerStatefulWidget {
  const FeuilleDApprobationDeRemise({
    super.key,
    this.surValidation,
    this.motif = "Le prix, le stock ou le crédit demande l'accord d'un gérant.",
  });

  // permet de reutiliser la feuille pour une vente atomique avec credit
  final Future<String?> Function(String approbateurId, String pin)? surValidation;
  final String motif;

  @override
  ConsumerState<FeuilleDApprobationDeRemise> createState() => _EtatFeuilleDApprobation();
}

class _EtatFeuilleDApprobation extends ConsumerState<FeuilleDApprobationDeRemise> {
  final TextEditingController _pin = TextEditingController();
  List<Utilisateur>? _approbateurs;
  String? _approbateurChoisi;
  String? _erreurDePin;
  String? _erreurGenerale;
  bool _estEnEnvoi = false;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  Future<void> _charger() async {
    final approbateurs = await ref
        .read(fournisseurControleurDeCaisse.notifier)
        .approbateursPossibles();
    if (!mounted) {
      return;
    }
    setState(() {
      _approbateurs = approbateurs;
      if (approbateurs.length == 1) {
        _approbateurChoisi = approbateurs.first.id;
      }
    });
  }

  Future<void> _confirmer() async {
    final approbateurId = _approbateurChoisi;
    final pin = _pin.text.trim();
    if (_estEnEnvoi) {
      return;
    }
    setState(() {
      _erreurDePin = null;
      _erreurGenerale = null;
      if (approbateurId == null) {
        _erreurGenerale = "Choisissez le gérant qui approuve";
      }
      if (pin.length < LONGUEUR_PIN_MINIMUM) {
        _erreurDePin = "Code de $LONGUEUR_PIN_MINIMUM à $LONGUEUR_PIN_MAXIMUM chiffres";
      }
    });
    if (approbateurId == null || _erreurDePin != null) {
      return;
    }
    setState(() => _estEnEnvoi = true);
    String? message;
    if (widget.surValidation != null) {
      message = await widget.surValidation!(approbateurId, pin);
    } else {
      message = await ref
          .read(fournisseurControleurDeCaisse.notifier)
          .approuverRemiseEtEncaisser(approbateurId: approbateurId, pin: pin);
    }
    if (!mounted) {
      return;
    }
    if (message == null) {
      Navigator.of(context).pop();
      return;
    }
    _pin.clear();
    setState(() {
      _estEnEnvoi = false;
      _erreurGenerale = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    final approbateurs = _approbateurs;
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
            Text(
              "Accord du gérant",
              style: JetonsTypographie.titre2.copyWith(color: jetons.texte),
            ),
            const SizedBox(height: ESPACE_4),
            Text(
              widget.motif,
              style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
            ),
            const SizedBox(height: ESPACE_16),
            if (approbateurs == null) const LinearProgressIndicator(),
            if (approbateurs != null && approbateurs.isEmpty)
              const BandeauErreur(message: "Aucun gérant actif ne peut approuver cette remise."),
            if (approbateurs != null)
              Wrap(
                spacing: ESPACE_8,
                runSpacing: ESPACE_8,
                children: [
                  for (final gerant in approbateurs)
                    ChoiceChip(
                      avatar: AvatarUtilisateur(nom: gerant.nom, taille: 24),
                      label: Text(gerant.nom),
                      selected: gerant.id == _approbateurChoisi,
                      onSelected: (_) => setState(() => _approbateurChoisi = gerant.id),
                    ),
                ],
              ),
            const SizedBox(height: ESPACE_12),
            TextField(
              controller: _pin,
              obscureText: true,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              maxLength: LONGUEUR_PIN_MAXIMUM,
              decoration: InputDecoration(
                labelText: "Code du gérant",
                counterText: "",
                errorText: _erreurDePin,
              ),
            ),
            const SizedBox(height: ESPACE_16),
            if (message != null) ...[
              BandeauErreur(message: message),
              const SizedBox(height: ESPACE_12),
            ],
            BoutonPrincipal(
              libelle: "Approuver et encaisser",
              estEnChargement: _estEnEnvoi,
              auClic: _confirmer,
            ),
          ],
        ),
      ),
    );
  }
}
