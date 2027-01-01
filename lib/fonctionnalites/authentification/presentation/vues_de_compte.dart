import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/authentification/presentation/controleur_de_connexion.dart";
import "package:go_mystock/noyau/composants/bandeau_erreur.dart";
import "package:go_mystock/noyau/composants/bouton_principal.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";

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
  final _confirmation = TextEditingController();
  bool _masquerMotDePasse = true;
  bool _masquerConfirmation = true;

  @override
  void dispose() {
    _email.dispose();
    _motDePasse.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Widget _champEmail() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        key: const Key("champ_email"),
        controller: _email,
        keyboardType: TextInputType.emailAddress,
        decoration: const InputDecoration(labelText: "Adresse e-mail"),
      ),
    );
  }

  Widget _champSecret({
    required Key cle,
    required TextEditingController controleur,
    required String libelle,
    required bool masque,
    required VoidCallback surBascule,
  }) {
    var icone = Icons.visibility_off;
    var info = "Masquer";
    if (masque) {
      icone = Icons.visibility;
      info = "Afficher";
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        key: cle,
        controller: controleur,
        obscureText: masque,
        decoration: InputDecoration(
          labelText: libelle,
          suffixIcon: IconButton(
            tooltip: info,
            icon: Icon(icone),
            onPressed: surBascule,
          ),
        ),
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
      action = "Continuer";
    }
    if (widget.codeOublie) {
      titre = "Code oublié : reconnectez-vous";
    }

    void valider() {
      if (widget.creation) {
        controleur.commencerInscriptionEmail(
          email: _email.text,
          motDePasse: _motDePasse.text,
          confirmation: _confirmation.text,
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
        controleur.connecterParGoogle(nomDeBoutique: "", nomDuGerant: "", pin: "");
      } else {
        controleur.seConnecterParGoogle(codeOublie: widget.codeOublie);
      }
    }

    VoidCallback? actionGoogle = google;
    if (etat.estEnVerification) {
      actionGoogle = null;
    }

    final boutonGoogle = OutlinedButton.icon(
      onPressed: actionGoogle,
      icon: const Icon(Icons.login),
      label: const Text("Continuer avec Google"),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(titre, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 16),
        if (widget.creation) ...[
          boutonGoogle,
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 12),
        ],
        _champEmail(),
        _champSecret(
          cle: const Key("champ_mot_de_passe"),
          controleur: _motDePasse,
          libelle: "Mot de passe",
          masque: _masquerMotDePasse,
          surBascule: () => setState(() => _masquerMotDePasse = !_masquerMotDePasse),
        ),
        if (widget.creation)
          _champSecret(
            cle: const Key("champ_confirmation_mdp"),
            controleur: _confirmation,
            libelle: "Confirmer le mot de passe",
            masque: _masquerConfirmation,
            surBascule: () => setState(() => _masquerConfirmation = !_masquerConfirmation),
          ),
        if (message != null) ...[
          BandeauErreur(message: message),
          const SizedBox(height: 12),
        ],
        BoutonPrincipal(
          libelle: action,
          estEnChargement: etat.estEnVerification,
          auClic: valider,
        ),
        if (!widget.creation) ...[
          const SizedBox(height: 8),
          boutonGoogle,
        ],
        if (widget.surCreation != null)
          TextButton.icon(
            onPressed: widget.surCreation,
            icon: const Icon(Icons.person_add_outlined),
            label: const Text("Créer un compte"),
          ),
        if (widget.surRetour != null)
          TextButton.icon(
            onPressed: widget.surRetour,
            icon: const Icon(Icons.arrow_back),
            label: const Text("Retour"),
          ),
      ],
    );
  }
}

class VueVerificationEmail extends ConsumerWidget {
  const VueVerificationEmail({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final etat = ref.watch(fournisseurControleurDeConnexion);
    final controleur = ref.read(fournisseurControleurDeConnexion.notifier);
    final email = etat.emailEnAttente ?? "";
    final message = etat.messageDErreur;
    final info = etat.messageDInfo;
    final jetons = context.jetons;

    VoidCallback? actionRenvoyer = controleur.renvoyerLienEmail;
    VoidCallback? actionAnnuler = controleur.annulerInscription;
    if (etat.estEnVerification) {
      actionRenvoyer = null;
      actionAnnuler = null;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(Icons.mark_email_read_outlined, size: 48, color: jetons.primaire),
        const SizedBox(height: 12),
        Text(
          "Ouvrez le lien reçu par e-mail",
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        Text(
          "Nous avons envoyé un lien de confirmation à $email. "
          "Ouvrez ce lien (ce n'est pas un code), puis revenez ici. "
          "Si vous ne voyez rien, regardez dans vos courriers indésirables (spam).",
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        if (info != null) ...[
          Text(info, textAlign: TextAlign.center, style: TextStyle(color: jetons.succes)),
          const SizedBox(height: 12),
        ],
        if (message != null) ...[
          BandeauErreur(message: message),
          const SizedBox(height: 12),
        ],
        BoutonPrincipal(
          libelle: "J'ai cliqué",
          estEnChargement: etat.estEnVerification,
          auClic: controleur.verifierLienEmail,
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: actionRenvoyer,
          icon: const Icon(Icons.refresh),
          label: const Text("Renvoyer"),
        ),
        TextButton.icon(
          onPressed: actionAnnuler,
          icon: const Icon(Icons.close),
          label: const Text("Annuler"),
        ),
      ],
    );
  }
}

class VueDetailsBoutique extends ConsumerStatefulWidget {
  const VueDetailsBoutique({super.key});

  @override
  ConsumerState<VueDetailsBoutique> createState() => _EtatVueDetailsBoutique();
}

class _EtatVueDetailsBoutique extends ConsumerState<VueDetailsBoutique> {
  final _boutique = TextEditingController();
  final _nom = TextEditingController();
  final _code = TextEditingController();
  final _confirmationCode = TextEditingController();
  bool _masquerCode = true;
  bool _masquerConfirmation = true;

  @override
  void initState() {
    super.initState();
    final nomPropose = ref.read(fournisseurControleurDeConnexion).nomPropose ?? "";
    if (nomPropose.isNotEmpty) {
      _nom.text = nomPropose;
    }
  }

  @override
  void dispose() {
    _boutique.dispose();
    _nom.dispose();
    _code.dispose();
    _confirmationCode.dispose();
    super.dispose();
  }

  Widget _champCode({
    required Key cle,
    required TextEditingController controleur,
    required String libelle,
    required bool masque,
    required VoidCallback surBascule,
  }) {
    var icone = Icons.visibility_off;
    var info = "Masquer";
    if (masque) {
      icone = Icons.visibility;
      info = "Afficher";
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        key: cle,
        controller: controleur,
        keyboardType: TextInputType.number,
        obscureText: masque,
        maxLength: 6,
        decoration: InputDecoration(
          labelText: libelle,
          suffixIcon: IconButton(
            tooltip: info,
            icon: Icon(icone),
            onPressed: surBascule,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final etat = ref.watch(fournisseurControleurDeConnexion);
    final controleur = ref.read(fournisseurControleurDeConnexion.notifier);
    final message = etat.messageDErreur;
    VoidCallback? actionAnnuler = controleur.annulerInscription;
    if (etat.estEnVerification) {
      actionAnnuler = null;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          "Votre boutique",
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TextField(
            key: const Key("champ_boutique"),
            controller: _boutique,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: "Nom de la boutique"),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TextField(
            key: const Key("champ_nom_gerant"),
            controller: _nom,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: "Votre nom"),
          ),
        ),
        _champCode(
          cle: const Key("champ_pin_1"),
          controleur: _code,
          libelle: "Code secret (4 à 6 chiffres)",
          masque: _masquerCode,
          surBascule: () => setState(() => _masquerCode = !_masquerCode),
        ),
        _champCode(
          cle: const Key("champ_pin_2"),
          controleur: _confirmationCode,
          libelle: "Confirmer le code secret",
          masque: _masquerConfirmation,
          surBascule: () => setState(() => _masquerConfirmation = !_masquerConfirmation),
        ),
        if (message != null) ...[
          BandeauErreur(message: message),
          const SizedBox(height: 12),
        ],
        BoutonPrincipal(
          libelle: "Créer ma boutique",
          estEnChargement: etat.estEnVerification,
          auClic: () => controleur.finaliserInscription(
            nomDeBoutique: _boutique.text,
            nomDuGerant: _nom.text,
            pin: _code.text,
            confirmationPin: _confirmationCode.text,
          ),
        ),
        TextButton.icon(
          onPressed: actionAnnuler,
          icon: const Icon(Icons.close),
          label: const Text("Annuler"),
        ),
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
