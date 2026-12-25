import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/utilisateurs/presentation/champ_de_code.dart";
import "package:go_mystock/fonctionnalites/utilisateurs/presentation/controleur_des_utilisateurs.dart";
import "package:go_mystock/noyau/composants/bandeau_erreur.dart";
import "package:go_mystock/noyau/composants/bouton_principal.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";

// chacun change son propre code avec l'ancien, quel que soit son role
class FeuilleDeChangementDeCode extends ConsumerStatefulWidget {
  const FeuilleDeChangementDeCode({super.key});

  @override
  ConsumerState<FeuilleDeChangementDeCode> createState() => _EtatFeuilleDeChangement();
}

class _EtatFeuilleDeChangement extends ConsumerState<FeuilleDeChangementDeCode> {
  final TextEditingController _ancien = TextEditingController();
  final TextEditingController _nouveau = TextEditingController();
  final TextEditingController _confirmation = TextEditingController();
  String? _erreurDeAncien;
  String? _erreurDeNouveau;
  String? _erreurDeConfirmation;
  String? _erreurGenerale;
  bool _estEnEnvoi = false;

  @override
  void dispose() {
    _ancien.dispose();
    _nouveau.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _changer() async {
    if (_estEnEnvoi) {
      return;
    }
    setState(() {
      _erreurGenerale = null;
      _erreurDeAncien = SaisiesDeCode.erreurDeLongueur(_ancien.text, libelle: "Code actuel");
      _erreurDeNouveau = SaisiesDeCode.erreurDeLongueur(_nouveau.text, libelle: "Nouveau code");
      _erreurDeConfirmation = null;
      if (_nouveau.text != _confirmation.text) {
        _erreurDeConfirmation = "Les deux codes ne sont pas identiques";
      }
    });
    if (_erreurDeAncien != null || _erreurDeNouveau != null || _erreurDeConfirmation != null) {
      return;
    }
    setState(() => _estEnEnvoi = true);
    final message = await ref.read(fournisseurControleurDesUtilisateurs.notifier).changerMonCode(
      ancienPin: _ancien.text.trim(),
      nouveauPin: _nouveau.text.trim(),
    );
    if (!mounted) {
      return;
    }
    if (message == null) {
      Navigator.of(context).pop();
      return;
    }
    _ancien.clear();
    setState(() {
      _estEnEnvoi = false;
      _erreurGenerale = message;
    });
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
              "Changer mon code",
              style: JetonsTypographie.titre2.copyWith(color: jetons.texte),
            ),
            const SizedBox(height: ESPACE_16),
            ChampDeCode(
              controleur: _ancien,
              libelle: "Code actuel",
              messageDErreur: _erreurDeAncien,
            ),
            const SizedBox(height: ESPACE_12),
            ChampDeCode(
              controleur: _nouveau,
              libelle: "Nouveau code (4 à 6 chiffres)",
              messageDErreur: _erreurDeNouveau,
            ),
            const SizedBox(height: ESPACE_12),
            ChampDeCode(
              controleur: _confirmation,
              libelle: "Répétez le nouveau code",
              messageDErreur: _erreurDeConfirmation,
            ),
            const SizedBox(height: ESPACE_16),
            if (message != null) ...[
              BandeauErreur(message: message),
              const SizedBox(height: ESPACE_12),
            ],
            BoutonPrincipal(
              libelle: "Changer mon code",
              estEnChargement: _estEnEnvoi,
              auClic: _changer,
            ),
          ],
        ),
      ),
    );
  }
}
