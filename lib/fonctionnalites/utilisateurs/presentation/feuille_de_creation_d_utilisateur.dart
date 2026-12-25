import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/authentification/presentation/libelles_de_role.dart";
import "package:go_mystock/fonctionnalites/utilisateurs/presentation/champ_de_code.dart";
import "package:go_mystock/fonctionnalites/utilisateurs/presentation/controleur_des_utilisateurs.dart";
import "package:go_mystock/noyau/composants/bandeau_erreur.dart";
import "package:go_mystock/noyau/composants/bouton_principal.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";

class FeuilleDeCreationDUtilisateur extends ConsumerStatefulWidget {
  const FeuilleDeCreationDUtilisateur({super.key});

  @override
  ConsumerState<FeuilleDeCreationDUtilisateur> createState() => _EtatFeuilleDeCreation();
}

class _EtatFeuilleDeCreation extends ConsumerState<FeuilleDeCreationDUtilisateur> {
  static const List<Role> _ROLES = [Role.vendeur, Role.magasinier];

  final TextEditingController _nom = TextEditingController();
  final TextEditingController _code = TextEditingController();
  final TextEditingController _codeDuGerant = TextEditingController();
  Role _role = Role.vendeur;
  String? _erreurDeNom;
  String? _erreurDeCode;
  String? _erreurDuCodeDuGerant;
  String? _erreurGenerale;
  bool _estEnEnvoi = false;

  @override
  void dispose() {
    _nom.dispose();
    _code.dispose();
    _codeDuGerant.dispose();
    super.dispose();
  }

  Future<void> _creer() async {
    if (_estEnEnvoi) {
      return;
    }
    final nom = _nom.text.trim();
    setState(() {
      _erreurGenerale = null;
      _erreurDeNom = null;
      if (nom.isEmpty) {
        _erreurDeNom = "Indiquez le nom";
      }
      _erreurDeCode = SaisiesDeCode.erreurDeLongueur(_code.text, libelle: "Code du compte");
      _erreurDuCodeDuGerant = SaisiesDeCode.erreurDeLongueur(
        _codeDuGerant.text,
        libelle: "Votre code",
      );
    });
    if (_erreurDeNom != null || _erreurDeCode != null || _erreurDuCodeDuGerant != null) {
      return;
    }
    setState(() => _estEnEnvoi = true);
    final message = await ref.read(fournisseurControleurDesUtilisateurs.notifier).creer(
      nom: nom,
      role: _role,
      pin: _code.text.trim(),
      pinDuGerant: _codeDuGerant.text.trim(),
    );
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
              "Ajouter un compte",
              style: JetonsTypographie.titre2.copyWith(color: jetons.texte),
            ),
            const SizedBox(height: ESPACE_16),
            TextField(
              controller: _nom,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: "Nom", errorText: _erreurDeNom),
            ),
            const SizedBox(height: ESPACE_12),
            SegmentedButton<Role>(
              segments: [
                for (final role in _ROLES)
                  ButtonSegment(value: role, label: Text(LibellesDeRole.pour(role))),
              ],
              selected: {_role},
              onSelectionChanged: (choix) => setState(() => _role = choix.first),
            ),
            const SizedBox(height: ESPACE_12),
            ChampDeCode(
              controleur: _code,
              libelle: "Code du compte (4 à 6 chiffres)",
              messageDErreur: _erreurDeCode,
            ),
            const SizedBox(height: ESPACE_12),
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
              libelle: "Créer le compte",
              estEnChargement: _estEnEnvoi,
              auClic: _creer,
            ),
          ],
        ),
      ),
    );
  }
}
