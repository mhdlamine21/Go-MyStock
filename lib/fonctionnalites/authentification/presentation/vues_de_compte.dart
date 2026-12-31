import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/authentification/presentation/controleur_de_connexion.dart";
import "package:go_mystock/noyau/composants/bandeau_erreur.dart";
import "package:go_mystock/noyau/composants/bouton_principal.dart";

class VueDeCompte extends ConsumerStatefulWidget {
  const VueDeCompte.connexion({super.key, required this.surCreation})
      : codeOublie = false,
        creation = false,
        surRetour = null;

  const VueDeCompte.codeOublie({super.key, required this.surRetour})
      : codeOublie = true,
        creation = false,
        surCreation = null;

  const VueDeCompte.creation({super.key, required this.surRetour})
      : codeOublie = false,
        creation = true,
        surCreation = null;

  final bool codeOublie;
  final bool creation;
  final VoidCallback? surCreation;
  final VoidCallback? surRetour;

  @override
  ConsumerState<VueDeCompte> createState() => _EtatVueDeCompte();
}

class _EtatVueDeCompte extends ConsumerState<VueDeCompte> {
  final _email = TextEditingController();
  final _motDePasse = TextEditingController();
  final _boutique = TextEditingController();
  final _nom = TextEditingController();
  final _code = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _motDePasse.dispose();
    _boutique.dispose();
    _nom.dispose();
    _code.dispose();
    super.dispose();
  }

  Widget _champ(TextEditingController controleur, String libelle, {bool masque = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controleur,
        obscureText: masque,
        decoration: InputDecoration(labelText: libelle),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final etat = ref.watch(fournisseurControleurDeConnexion);
    final controleur = ref.read(fournisseurControleurDeConnexion.notifier);
    final message = etat.messageDErreur;

    var titre = "Connexion";
    var action = "Se connecter";
    if (widget.creation) {
      titre = "Créer un compte";
      action = "Créer mon compte";
    }
    if (widget.codeOublie) {
      titre = "Code oublié : reconnectez-vous";
    }

    void valider() {
      if (widget.creation) {
        controleur.inscrireGerantCloud(
          email: _email.text,
          motDePasse: _motDePasse.text,
          nomDeBoutique: _boutique.text,
          nomDuGerant: _nom.text,
          pin: _code.text,
        );
      } else {
        controleur.seConnecterParEmail(
          email: _email.text,
          motDePasse: _motDePasse.text,
          codeOublie: widget.codeOublie,
        );
      }
    }

    void google() {
      if (widget.creation) {
        controleur.connecterParGoogle(
          nomDeBoutique: _boutique.text,
          nomDuGerant: _nom.text,
          pin: _code.text,
        );
      } else {
        controleur.seConnecterParGoogle(codeOublie: widget.codeOublie);
      }
    }

    VoidCallback? actionGoogle = google;
    if (etat.estEnVerification) {
      actionGoogle = null;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(titre, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 16),
        _champ(_email, "Adresse e-mail"),
        _champ(_motDePasse, "Mot de passe", masque: true),
        if (widget.creation) ...[
          _champ(_boutique, "Nom de la boutique"),
          _champ(_nom, "Votre nom"),
          _champ(_code, "Code secret (4 à 6 chiffres)", masque: true),
        ],
        if (message != null) ...[
          BandeauErreur(message: message),
          const SizedBox(height: 12),
        ],
        BoutonPrincipal(
          libelle: action,
          estEnChargement: etat.estEnVerification,
          auClic: valider,
        ),
        const SizedBox(height: 8),
        OutlinedButton(onPressed: actionGoogle, child: const Text("Continuer avec Google")),
        if (widget.surCreation != null)
          TextButton(onPressed: widget.surCreation, child: const Text("Créer un compte")),
        if (widget.surRetour != null)
          TextButton(onPressed: widget.surRetour, child: const Text("Retour")),
      ],
    );
  }
}

class VueNouveauCode extends ConsumerStatefulWidget {
  const VueNouveauCode({super.key});

  @override
  ConsumerState<VueNouveauCode> createState() => _EtatVueNouveauCode();
}

class _EtatVueNouveauCode extends ConsumerState<VueNouveauCode> {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final etat = ref.watch(fournisseurControleurDeConnexion);
    final message = etat.messageDErreur;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text("Choisissez votre code secret", textAlign: TextAlign.center),
        const SizedBox(height: 16),
        TextField(
          controller: _code,
          keyboardType: TextInputType.number,
          obscureText: true,
          maxLength: 6,
          decoration: const InputDecoration(labelText: "Code (4 à 6 chiffres)"),
        ),
        if (message != null) ...[
          BandeauErreur(message: message),
          const SizedBox(height: 12),
        ],
        BoutonPrincipal(
          libelle: "Enregistrer",
          estEnChargement: etat.estEnVerification,
          auClic: () => ref
              .read(fournisseurControleurDeConnexion.notifier)
              .definirNouveauCode(_code.text),
        ),
      ],
    );
  }
}
