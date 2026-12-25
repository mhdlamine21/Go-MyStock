import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente_consultee.dart";
import "package:go_mystock/fonctionnalites/ventes/presentation/controleur_d_historique.dart";
import "package:go_mystock/fonctionnalites/ventes/presentation/formatage_d_historique.dart";
import "package:go_mystock/noyau/composants/bandeau_erreur.dart";
import "package:go_mystock/noyau/composants/bouton_principal.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";

// motifs proposes en un clic, comme pour les pertes : les rapports comptent les memes mots
abstract final class MotifsDAnnulation {
  static const String AUTRE = "Autre";
  static const List<String> PROPOSES = [
    "Erreur de caisse",
    "Client a renoncé",
    "Retour produit",
    AUTRE,
  ];
}

class FeuilleDAnnulation extends ConsumerStatefulWidget {
  const FeuilleDAnnulation({super.key, required this.vente});

  final VenteConsultee vente;

  @override
  ConsumerState<FeuilleDAnnulation> createState() => _EtatFeuilleDAnnulation();
}

class _EtatFeuilleDAnnulation extends ConsumerState<FeuilleDAnnulation> {
  final TextEditingController _motifLibre = TextEditingController();
  final TextEditingController _pin = TextEditingController();
  String _motifChoisi = MotifsDAnnulation.PROPOSES.first;
  String? _erreurDeMotif;
  String? _erreurDePin;
  String? _erreurGenerale;
  bool _estEnEnvoi = false;

  @override
  void dispose() {
    _motifLibre.dispose();
    _pin.dispose();
    super.dispose();
  }

  String get _motifFinal {
    if (_motifChoisi == MotifsDAnnulation.AUTRE) {
      return _motifLibre.text.trim();
    }
    return _motifChoisi;
  }

  Future<void> _confirmer() async {
    if (_estEnEnvoi) {
      return;
    }
    final motif = _motifFinal;
    final pin = _pin.text.trim();
    setState(() {
      _erreurDeMotif = null;
      _erreurDePin = null;
      _erreurGenerale = null;
      if (motif.isEmpty) {
        _erreurDeMotif = "Précisez le motif";
      }
      if (pin.length < 4) {
        _erreurDePin = "Saisissez votre code (4 à 6 chiffres)";
      }
    });
    if (_erreurDeMotif != null || _erreurDePin != null) {
      return;
    }
    setState(() => _estEnEnvoi = true);
    final message = await ref.read(fournisseurControleurDHistorique.notifier).annuler(
      venteId: widget.vente.id,
      motif: motif,
      pin: pin,
    );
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
    final vente = widget.vente;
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
              "Annuler cette vente",
              style: JetonsTypographie.titre2.copyWith(color: jetons.texte),
            ),
            Text(
              "${FormatageDHistorique.heure(vente.creeLe)} · ${vente.total.formater()}",
              style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
            ),
            const SizedBox(height: ESPACE_4),
            Text(
              "Le stock est remis en rayon, lot par lot. "
              "L'argent rendu au client se règle en caisse.",
              style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
            ),
            const SizedBox(height: ESPACE_16),
            Wrap(
              spacing: ESPACE_8,
              runSpacing: ESPACE_8,
              children: [
                for (final motif in MotifsDAnnulation.PROPOSES)
                  ChoiceChip(
                    label: Text(motif),
                    selected: motif == _motifChoisi,
                    onSelected: (_) => setState(() => _motifChoisi = motif),
                  ),
              ],
            ),
            if (_motifChoisi == MotifsDAnnulation.AUTRE) ...[
              const SizedBox(height: ESPACE_12),
              TextField(
                controller: _motifLibre,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(labelText: "Motif", errorText: _erreurDeMotif),
              ),
            ],
            const SizedBox(height: ESPACE_12),
            TextField(
              controller: _pin,
              obscureText: true,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              maxLength: 6,
              decoration: InputDecoration(
                labelText: "Votre code de gérant",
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
              libelle: "Confirmer l'annulation",
              estEnChargement: _estEnEnvoi,
              auClic: _confirmer,
            ),
          ],
        ),
      ),
    );
  }
}
