import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_svg/flutter_svg.dart";

import "package:go_mystock/fonctionnalites/authentification/domaine/entites/utilisateur.dart";
import "package:go_mystock/fonctionnalites/authentification/presentation/controleur_de_connexion.dart";
import "package:go_mystock/fonctionnalites/authentification/presentation/etat_de_connexion.dart";
import "package:go_mystock/fonctionnalites/authentification/presentation/libelles_de_role.dart";
import "package:go_mystock/fonctionnalites/authentification/presentation/pave_pin.dart";
import "package:go_mystock/noyau/composants/avatar_utilisateur.dart";
import "package:go_mystock/noyau/composants/bandeau_erreur.dart";
import "package:go_mystock/noyau/composants/bouton_principal.dart";
import "package:go_mystock/noyau/composants/ecran_de_chargement.dart";
import "package:go_mystock/noyau/theme/classe_de_largeur.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";

// ecran plein, sans barre de navigation : personne n'entre dans l'application sans code
class EcranDeConnexion extends ConsumerStatefulWidget {
  const EcranDeConnexion({super.key});

  @override
  ConsumerState<EcranDeConnexion> createState() => _EtatEcranDeConnexion();
}

class _EtatEcranDeConnexion extends ConsumerState<EcranDeConnexion> {
  final TextEditingController _nomDeBoutique = TextEditingController();
  final TextEditingController _nomDuGerant = TextEditingController();
  final TextEditingController _pinDeConfiguration = TextEditingController();
  final TextEditingController _code = TextEditingController();
  final TextEditingController _nomDeLInvite = TextEditingController();
  final TextEditingController _pinDeLInvite = TextEditingController();

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(fournisseurControleurDeConnexion.notifier).demarrer());
  }

  @override
  void dispose() {
    _nomDeBoutique.dispose();
    _nomDuGerant.dispose();
    _pinDeConfiguration.dispose();
    _code.dispose();
    _nomDeLInvite.dispose();
    _pinDeLInvite.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final etat = ref.watch(fournisseurControleurDeConnexion);
    final largeur = MediaQuery.sizeOf(context).width;
    final marge = ClasseDeLargeur.depuisLargeur(largeur).margeEcran;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: SingleChildScrollView(
              padding: EdgeInsets.all(marge),
              child: _contenu(etat),
            ),
          ),
        ),
      ),
    );
  }

  Widget _contenu(EtatDeConnexion etat) {
    switch (etat.phase) {
      case PhaseDeConnexion.chargement:
        return const Center(child: CircularProgressIndicator());
      case PhaseDeConnexion.configuration:
        return _configuration(etat);
      case PhaseDeConnexion.rejointe:
        return _rejointe(etat);
      case PhaseDeConnexion.choixUtilisateur:
        return _choixUtilisateur(etat);
      case PhaseDeConnexion.saisieDuPin:
        return _saisieDuPin(etat);
    }
  }

  Widget _logo() {
    final jetons = context.jetons;
    final largeur = MediaQuery.sizeOf(context).width;
    final estTresCompact = largeur < ClasseDeLargeur.SEUIL_COMPACT;
    final hauteur = estTresCompact ? 52.0 : 62.0;
    return Padding(
      padding: const EdgeInsets.only(bottom: ESPACE_16),
      child: Center(
        child: Semantics(
          label: "Logo Go MyStock",
          image: true,
          child: Container(
            width: hauteur * 1.4,
            height: hauteur,
            padding: const EdgeInsets.symmetric(
              horizontal: ESPACE_12,
              vertical: ESPACE_8,
            ),
            decoration: BoxDecoration(
              color: jetons.surface,
              borderRadius: BorderRadius.circular(RAYON_CARTE),
              border: Border.all(
                color: jetons.primaire.withValues(alpha: 0.22),
                width: 1.2,
              ),
            ),
            child: SvgPicture.asset(CHEMIN_LOGO_MARQUE, fit: BoxFit.contain),
          ),
        ),
      ),
    );
  }

  Widget _titre(String titre, String? sousTitre) {
    final jetons = context.jetons;
    return Column(
      children: [
        Text(
          titre,
          textAlign: TextAlign.center,
          style: JetonsTypographie.titre1.copyWith(color: jetons.texte),
        ),
        if (sousTitre != null) ...[
          const SizedBox(height: ESPACE_8),
          Text(
            sousTitre,
            textAlign: TextAlign.center,
            style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
          ),
        ],
        const SizedBox(height: ESPACE_24),
      ],
    );
  }

  Widget _erreur(EtatDeConnexion etat) {
    final message = etat.messageDErreur;
    if (message == null) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: ESPACE_12),
      child: BandeauErreur(message: message),
    );
  }

  Widget _configuration(EtatDeConnexion etat) {
    final controleur = ref.read(fournisseurControleurDeConnexion.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _logo(),
        _titre("Bienvenue sur Go MyStock", "Créons votre boutique. Cela prend une minute."),
        TextField(
          controller: _nomDeBoutique,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: "Nom de la boutique"),
        ),
        const SizedBox(height: ESPACE_12),
        TextField(
          controller: _nomDuGerant,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: "Votre nom"),
        ),
        const SizedBox(height: ESPACE_12),
        TextField(
          controller: _pinDeConfiguration,
          keyboardType: TextInputType.number,
          obscureText: true,
          maxLength: 6,
          decoration: const InputDecoration(
            labelText: "Code secret (4 à 6 chiffres)",
            helperText: "Vous le saisirez à chaque ouverture de la caisse.",
          ),
        ),
        const SizedBox(height: ESPACE_12),
        _erreur(etat),
        BoutonPrincipal(
          libelle: "Créer ma boutique",
          estEnChargement: etat.estEnVerification,
          auClic: () => controleur.configurer(
            nomDeBoutique: _nomDeBoutique.text,
            nomDuGerant: _nomDuGerant.text,
            pin: _pinDeConfiguration.text,
          ),
        ),
        const SizedBox(height: ESPACE_8),
        TextButton(
          onPressed: controleur.ouvrirLaRejointe,
          child: const Text("J'ai un code d'invitation"),
        ),
      ],
    );
  }

  Widget _rejointe(EtatDeConnexion etat) {
    final controleur = ref.read(fournisseurControleurDeConnexion.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _logo(),
        _titre(
          "Rejoindre une boutique",
          "Demandez au gérant un code d'invitation (Menu, Appareils). "
              "Il fixe votre rôle. Vous choisissez votre propre code secret.",
        ),
        TextField(
          controller: _code,
          keyboardType: TextInputType.number,
          maxLength: 8,
          decoration: const InputDecoration(labelText: "Code d'invitation (8 chiffres)"),
        ),
        const SizedBox(height: ESPACE_12),
        TextField(
          controller: _nomDeLInvite,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: "Votre nom"),
        ),
        const SizedBox(height: ESPACE_12),
        TextField(
          controller: _pinDeLInvite,
          keyboardType: TextInputType.number,
          obscureText: true,
          maxLength: 6,
          decoration: const InputDecoration(
            labelText: "Votre code secret (4 à 6 chiffres)",
            helperText: "Vous le saisirez à chaque ouverture de la caisse.",
          ),
        ),
        const SizedBox(height: ESPACE_12),
        _erreur(etat),
        BoutonPrincipal(
          libelle: "Rejoindre la boutique",
          estEnChargement: etat.estEnVerification,
          auClic: () => controleur.rejoindre(
            code: _code.text,
            nomDeLUtilisateur: _nomDeLInvite.text,
            pin: _pinDeLInvite.text,
          ),
        ),
        const SizedBox(height: ESPACE_8),
        TextButton(
          onPressed: controleur.revenirALaCreation,
          child: const Text("Créer ma propre boutique"),
        ),
      ],
    );
  }

  Widget _choixUtilisateur(EtatDeConnexion etat) {
    final controleur = ref.read(fournisseurControleurDeConnexion.notifier);
    return Column(
      children: [
        _logo(),
        _titre("Qui êtes-vous ?", "Choisissez votre nom pour entrer."),
        _erreur(etat),
        for (final utilisateur in etat.utilisateurs)
          Padding(
            padding: const EdgeInsets.only(bottom: ESPACE_8),
            child: _tuileUtilisateur(
              utilisateur,
              () => controleur.choisir(utilisateur),
              estSansCode: etat.identifiantsSansCode.contains(utilisateur.id),
            ),
          ),
      ],
    );
  }

  Widget _tuileUtilisateur(
    Utilisateur utilisateur,
    VoidCallback auClic, {
    bool estSansCode = false,
  }) {
    var detail = LibellesDeRole.pour(utilisateur.role);
    if (estSansCode) {
      detail = "$detail · code à définir par le gérant";
    }
    final jetons = context.jetons;
    return Semantics(
      button: true,
      label: "${utilisateur.nom}, $detail",
      excludeSemantics: true,
      child: InkWell(
        onTap: auClic,
        borderRadius: BorderRadius.circular(RAYON_CARTE),
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.all(ESPACE_12),
          decoration: BoxDecoration(
            color: jetons.surface,
            borderRadius: BorderRadius.circular(RAYON_CARTE),
            border: Border.all(color: jetons.bordure),
          ),
          child: Row(
            children: [
              AvatarUtilisateur(nom: utilisateur.nom),
              const SizedBox(width: ESPACE_12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      utilisateur.nom,
                      style: JetonsTypographie.titre3.copyWith(color: jetons.texte),
                    ),
                    Text(
                      detail,
                      style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _saisieDuPin(EtatDeConnexion etat) {
    final controleur = ref.read(fournisseurControleurDeConnexion.notifier);
    final utilisateur = etat.utilisateurChoisi;
    final nom = utilisateur?.nom ?? "";
    return Column(
      children: [
        AvatarUtilisateur(nom: nom, taille: 64),
        const SizedBox(height: ESPACE_12),
        _titre("Bonjour $nom", "Entrez votre code secret."),
        PointsDuPin(nombreSaisi: etat.chiffresSaisis.length),
        const SizedBox(height: ESPACE_16),
        _erreur(etat),
        PavePin(
          surChiffre: controleur.ajouterChiffre,
          surEffacement: controleur.effacerUnChiffre,
          surValidation: controleur.valider,
          estDesactive: etat.estEnVerification,
        ),
        if (etat.utilisateurs.length > 1)
          TextButton(onPressed: controleur.changerDeCompte, child: const Text("Changer de compte")),
      ],
    );
  }
}
