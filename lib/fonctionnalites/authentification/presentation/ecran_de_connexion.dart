import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_svg/flutter_svg.dart";

import "package:go_mystock/fonctionnalites/authentification/domaine/entites/utilisateur.dart";
import "package:go_mystock/fonctionnalites/authentification/donnees/service_biometrie.dart";
import "package:go_mystock/fonctionnalites/authentification/presentation/controleur_de_connexion.dart";
import "package:go_mystock/fonctionnalites/authentification/presentation/etat_de_connexion.dart";
import "package:go_mystock/fonctionnalites/authentification/presentation/libelles_de_role.dart";
import "package:go_mystock/fonctionnalites/authentification/presentation/pave_pin.dart";
import "package:go_mystock/fonctionnalites/authentification/presentation/vues_de_compte.dart";
import "package:go_mystock/noyau/composants/avatar_utilisateur.dart";
import "package:go_mystock/noyau/composants/bandeau_erreur.dart";
import "package:go_mystock/noyau/composants/bouton_principal.dart";
import "package:go_mystock/noyau/composants/ecran_de_chargement.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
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

class _EtatEcranDeConnexion extends ConsumerState<EcranDeConnexion>
    with WidgetsBindingObserver {
  final TextEditingController _nomDeBoutique = TextEditingController();
  final TextEditingController _nomDuGerant = TextEditingController();
  final TextEditingController _pinDeConfiguration = TextEditingController();
  final TextEditingController _emailCloud = TextEditingController();
  final TextEditingController _motDePasseCloud = TextEditingController();
  bool _creation = false;
  bool _codeOublie = false;
  String? _biometrieAutoTenteePour;
  bool _biometrieEnCours = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(() => ref.read(fournisseurControleurDeConnexion.notifier).demarrer());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _nomDeBoutique.dispose();
    _nomDuGerant.dispose();
    _pinDeConfiguration.dispose();
    _emailCloud.dispose();
    _motDePasseCloud.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState etatApp) {
    // au retour au premier plan sur l'ecran PIN, on repropose la biometrie automatiquement
    if (etatApp == AppLifecycleState.paused) {
      _biometrieAutoTenteePour = null;
    } else if (etatApp == AppLifecycleState.resumed) {
      final etat = ref.read(fournisseurControleurDeConnexion);
      final utilisateur = etat.utilisateurChoisi;
      if (etat.phase == PhaseDeConnexion.saisieDuPin && utilisateur != null && !_codeOublie) {
        _biometrieAutoTenteePour = null;
        _tenterBiometrieAuto(utilisateur.id);
      }
    }
  }

  Future<void> _tenterBiometrieAuto(String utilisateurId) async {
    if (_biometrieEnCours || _biometrieAutoTenteePour == utilisateurId) {
      return;
    }
    _biometrieAutoTenteePour = utilisateurId;
    _biometrieEnCours = true;
    try {
      final possible = await _peutBiometrie(utilisateurId);
      if (!possible || !mounted) {
        return;
      }
      final etat = ref.read(fournisseurControleurDeConnexion);
      if (etat.phase != PhaseDeConnexion.saisieDuPin ||
          etat.utilisateurChoisi?.id != utilisateurId ||
          _codeOublie) {
        return;
      }
      await ref
          .read(fournisseurControleurDeConnexion.notifier)
          .ouvrirParBiometrie(silencieuxSiEchec: true);
    } finally {
      _biometrieEnCours = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final etat = ref.watch(fournisseurControleurDeConnexion);
    ref.listen<EtatDeConnexion>(fournisseurControleurDeConnexion, (avant, apres) {
      if (apres.phase != PhaseDeConnexion.saisieDuPin) {
        _biometrieAutoTenteePour = null;
        return;
      }
      final utilisateur = apres.utilisateurChoisi;
      if (utilisateur == null || _codeOublie) {
        return;
      }
      final vientDArriver = avant?.phase != PhaseDeConnexion.saisieDuPin ||
          avant?.utilisateurChoisi?.id != utilisateur.id;
      if (vientDArriver) {
        Future.microtask(() => _tenterBiometrieAuto(utilisateur.id));
      }
    });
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
        if (!ref.watch(fournisseurFirebaseActif)) {
          return _configuration(etat);
        }
        if (_creation) {
          return _avecLogo(VueDeCompte.creation(
            surRetour: () => setState(() => _creation = false),
          ));
        }
        return _avecLogo(VueDeCompte.connexion(
          surCreation: () => setState(() => _creation = true),
        ));
      case PhaseDeConnexion.verificationEmail:
        return _avecLogo(const VueVerificationEmail());
      case PhaseDeConnexion.detailsBoutique:
        return _avecLogo(const VueDetailsBoutique());
      case PhaseDeConnexion.choixUtilisateur:
        return _choixUtilisateur(etat);
      case PhaseDeConnexion.saisieDuPin:
        if (_codeOublie) {
          return _avecLogo(VueDeCompte.codeOublie(
            surRetour: () => setState(() => _codeOublie = false),
          ));
        }
        return _saisieDuPin(etat);
      case PhaseDeConnexion.nouveauCode:
        return _avecLogo(const VueNouveauCode());
    }
  }

  Widget _avecLogo(Widget vue) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [_logo(), vue],
    );
  }

  Widget _logo() {
    final largeur = MediaQuery.sizeOf(context).width;
    final estTresCompact = largeur < ClasseDeLargeur.SEUIL_COMPACT;
    final hauteur = estTresCompact ? 48.0 : 58.0;
    return Padding(
      padding: const EdgeInsets.only(bottom: ESPACE_16),
      child: Center(
        child: Semantics(
          label: "Logo Go MyStock",
          image: true,
          child: SizedBox(
            width: hauteur * (324 / 206),
            height: hauteur,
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
    VoidCallback? actionInscriptionCloud;
    VoidCallback? actionGoogle;
    if (!etat.estEnVerification) {
      actionInscriptionCloud = () => controleur.inscrireGerantCloud(
        email: _emailCloud.text,
        motDePasse: _motDePasseCloud.text,
        nomDeBoutique: _nomDeBoutique.text,
        nomDuGerant: _nomDuGerant.text,
        pin: _pinDeConfiguration.text,
      );
      actionGoogle = () => controleur.connecterParGoogle(
        nomDeBoutique: _nomDeBoutique.text,
        nomDuGerant: _nomDuGerant.text,
        pin: _pinDeConfiguration.text,
      );
    }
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
        if (ref.watch(fournisseurFirebaseActif)) ...[
          const SizedBox(height: ESPACE_24),
          const Divider(),
          const SizedBox(height: ESPACE_12),
          TextField(
            controller: _emailCloud,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: "Adresse e-mail (sauvegarde en ligne)",
            ),
          ),
          const SizedBox(height: ESPACE_12),
          TextField(
            controller: _motDePasseCloud,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: "Mot de passe (6 caractères min.)",
            ),
          ),
          const SizedBox(height: ESPACE_12),
          OutlinedButton(
            onPressed: actionInscriptionCloud,
            child: const Text("Créer avec e-mail et sauvegarde cloud"),
          ),
          const SizedBox(height: ESPACE_8),
          OutlinedButton(
            onPressed: actionGoogle,
            child: const Text("Continuer avec Google"),
          ),
        ],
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
        if (utilisateur != null)
          FutureBuilder<bool>(
            future: _peutBiometrie(utilisateur.id),
            builder: (contexte, capture) {
              if (capture.data != true) {
                return const SizedBox.shrink();
              }
              VoidCallback? actionBiometrie;
              if (!etat.estEnVerification) {
                actionBiometrie = controleur.ouvrirParBiometrie;
              }
              return Padding(
                padding: const EdgeInsets.only(top: ESPACE_8),
                child: OutlinedButton.icon(
                  onPressed: actionBiometrie,
                  icon: const Icon(Icons.fingerprint),
                  label: const Text("Utiliser l'empreinte ou le visage"),
                ),
              );
            },
          ),
        if (ref.watch(fournisseurFirebaseActif))
          TextButton(
            onPressed: () => setState(() => _codeOublie = true),
            child: const Text("Code oublié ?"),
          ),
        if (etat.utilisateurs.length > 1)
          TextButton(onPressed: controleur.changerDeCompte, child: const Text("Changer de compte")),
      ],
    );
  }

  Future<bool> _peutBiometrie(String utilisateurId) async {
    final service = ref.read(fournisseurServiceBiometrie);
    final active = await service.estActiveePour(utilisateurId);
    if (!active) {
      return false;
    }
    return service.estDisponible();
  }
}
