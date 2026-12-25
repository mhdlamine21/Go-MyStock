import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/authentification/domaine/entites/utilisateur.dart";
import "package:go_mystock/fonctionnalites/utilisateurs/presentation/champ_de_code.dart";
import "package:go_mystock/fonctionnalites/utilisateurs/presentation/controleur_des_utilisateurs.dart";
import "package:go_mystock/noyau/composants/bandeau_erreur.dart";
import "package:go_mystock/noyau/composants/bouton_principal.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";

enum _Action { nouveauCode, statut }

class FeuilleDeGestionDUtilisateur extends ConsumerStatefulWidget {
  const FeuilleDeGestionDUtilisateur({super.key, required this.utilisateur});

  final Utilisateur utilisateur;

  @override
  ConsumerState<FeuilleDeGestionDUtilisateur> createState() => _EtatFeuilleDeGestion();
}

class _EtatFeuilleDeGestion extends ConsumerState<FeuilleDeGestionDUtilisateur> {
  final TextEditingController _nouveauCode = TextEditingController();
  final TextEditingController _codeDuGerant = TextEditingController();
  _Action _action = _Action.nouveauCode;
  String? _erreurDeCode;
  String? _erreurDuCodeDuGerant;
  String? _erreurGenerale;
  bool _estEnEnvoi = false;

  @override
  void dispose() {
    _nouveauCode.dispose();
    _codeDuGerant.dispose();
    super.dispose();
  }

  Future<void> _valider() async {
    if (_estEnEnvoi) {
      return;
    }
    final doitSaisirUnCode = _action == _Action.nouveauCode;
    setState(() {
      _erreurGenerale = null;
      _erreurDeCode = null;
      if (doitSaisirUnCode) {
        _erreurDeCode = SaisiesDeCode.erreurDeLongueur(
          _nouveauCode.text,
          libelle: "Nouveau code",
        );
      }
      _erreurDuCodeDuGerant = SaisiesDeCode.erreurDeLongueur(
        _codeDuGerant.text,
        libelle: "Votre code",
      );
    });
    if (_erreurDeCode != null || _erreurDuCodeDuGerant != null) {
      return;
    }
    setState(() => _estEnEnvoi = true);
    final controleur = ref.read(fournisseurControleurDesUtilisateurs.notifier);
    final String? message;
    if (doitSaisirUnCode) {
      message = await controleur.reinitialiserLeCode(
        utilisateur: widget.utilisateur,
        nouveauPin: _nouveauCode.text.trim(),
        pinDuGerant: _codeDuGerant.text.trim(),
      );
    } else {
      message = await controleur.changerLeStatut(
        utilisateur: widget.utilisateur,
        estActif: !widget.utilisateur.estActif,
        pinDuGerant: _codeDuGerant.text.trim(),
      );
    }
    if (!mounted) {
      return;
    }
    if (message == null) {
      Navigator.of(context).pop();
      return;
    }
    _codeDuGerant.clear();
    setState(() {
      _estEnEnvoi = false;
      _erreurGenerale = message;
    });
  }

  String get _libelleDuStatut {
    if (widget.utilisateur.estActif) {
      return "Désactiver";
    }
    return "Réactiver";
  }

  String get _libelleDuBouton {
    if (_action == _Action.nouveauCode) {
      return "Définir le nouveau code";
    }
    if (widget.utilisateur.estActif) {
      return "Désactiver le compte";
    }
    return "Réactiver le compte";
  }

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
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
              widget.utilisateur.nom,
              style: JetonsTypographie.titre2.copyWith(color: jetons.texte),
            ),
            const SizedBox(height: ESPACE_16),
            SegmentedButton<_Action>(
              segments: [
                const ButtonSegment(value: _Action.nouveauCode, label: Text("Nouveau code")),
                ButtonSegment(value: _Action.statut, label: Text(_libelleDuStatut)),
              ],
              selected: {_action},
              onSelectionChanged: (choix) => setState(() => _action = choix.first),
            ),
            const SizedBox(height: ESPACE_12),
            if (_action == _Action.nouveauCode) ...[
              ChampDeCode(
                controleur: _nouveauCode,
                libelle: "Nouveau code (4 à 6 chiffres)",
                messageDErreur: _erreurDeCode,
              ),
              const SizedBox(height: ESPACE_12),
            ],
            if (_action == _Action.statut && widget.utilisateur.estActif) ...[
              Text(
                "Le compte ne pourra plus se connecter. Ses ventes restent dans l'historique.",
                style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
              ),
              const SizedBox(height: ESPACE_12),
            ],
            ChampDeCode(
              controleur: _codeDuGerant,
              libelle: "Votre code de gérant",
              messageDErreur: _erreurDuCodeDuGerant,
            ),
            const SizedBox(height: ESPACE_16),
            if (message != null) ...[
              BandeauErreur(message: message),
              const SizedBox(height: ESPACE_12),
            ],
            BoutonPrincipal(
              libelle: _libelleDuBouton,
              estEnChargement: _estEnEnvoi,
              auClic: _valider,
            ),
          ],
        ),
      ),
    );
  }
}
