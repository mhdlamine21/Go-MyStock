import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/operation_en_attente.dart";
import "package:go_mystock/fonctionnalites/synchronisation/presentation/controleur_de_synchro.dart";
import "package:go_mystock/fonctionnalites/synchronisation/presentation/libelles_de_synchro.dart";
import "package:go_mystock/noyau/composants/bandeau_erreur.dart";
import "package:go_mystock/noyau/composants/bouton_principal.dart";
import "package:go_mystock/noyau/constantes.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";

class FeuilleDEcartement extends ConsumerStatefulWidget {
  const FeuilleDEcartement({super.key, required this.operation});

  final OperationEnAttente operation;

  @override
  ConsumerState<FeuilleDEcartement> createState() => _EtatFeuilleDEcartement();
}

class _EtatFeuilleDEcartement extends ConsumerState<FeuilleDEcartement> {
  final TextEditingController _motif = TextEditingController();
  final TextEditingController _pin = TextEditingController();
  String? _erreurDeMotif;
  String? _erreurDePin;
  String? _erreurGenerale;
  bool _estEnEnvoi = false;

  @override
  void dispose() {
    _motif.dispose();
    _pin.dispose();
    super.dispose();
  }

  Future<void> _confirmer() async {
    if (_estEnEnvoi) {
      return;
    }
    final motif = _motif.text.trim();
    final pin = _pin.text.trim();
    setState(() {
      _erreurDeMotif = null;
      _erreurDePin = null;
      _erreurGenerale = null;
      if (motif.isEmpty) {
        _erreurDeMotif = "Précisez le motif";
      }
      if (pin.length < LONGUEUR_PIN_MINIMUM) {
        _erreurDePin = "Code de $LONGUEUR_PIN_MINIMUM à $LONGUEUR_PIN_MAXIMUM chiffres";
      }
    });
    if (_erreurDeMotif != null || _erreurDePin != null) {
      return;
    }
    setState(() => _estEnEnvoi = true);
    final message = await ref.read(fournisseurControleurDeSynchro.notifier).ecarter(
      operationId: widget.operation.id,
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
    final operation = widget.operation;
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
              "Écarter cette opération",
              style: JetonsTypographie.titre2.copyWith(color: jetons.texte),
            ),
            Text(
              "${LibellesDeSynchro.type(operation.typeDOperation)} · "
              "${LibellesDeSynchro.date(operation.creeLe)}",
              style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
            ),
            const SizedBox(height: ESPACE_4),
            Text(
              "L'opération ne sera plus envoyée au serveur. Elle n'est pas supprimée : "
              "elle reste dans la liste avec votre motif.",
              style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
            ),
            const SizedBox(height: ESPACE_16),
            TextField(
              controller: _motif,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: "Motif", errorText: _erreurDeMotif),
            ),
            const SizedBox(height: ESPACE_12),
            TextField(
              controller: _pin,
              obscureText: true,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              maxLength: LONGUEUR_PIN_MAXIMUM,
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
              libelle: "Écarter l'opération",
              estEnChargement: _estEnEnvoi,
              auClic: _confirmer,
            ),
          ],
        ),
      ),
    );
  }
}
