import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/authentification/domaine/depots/service_d_authentification_cloud.dart";
import "package:go_mystock/fonctionnalites/configuration/domaine/entites/parametres_de_boutique.dart";
import "package:go_mystock/fonctionnalites/configuration/presentation/controleur_des_parametres.dart";
import "package:go_mystock/fonctionnalites/configuration/presentation/etat_des_parametres.dart";
import "package:go_mystock/fonctionnalites/notifications/donnees/service_de_notifications.dart";
import "package:go_mystock/noyau/composants/bandeau_erreur.dart";
import "package:go_mystock/noyau/composants/bouton_principal.dart";
import "package:go_mystock/noyau/composants/etat_vide.dart";
import "package:go_mystock/noyau/composants/nom_icone.dart";
import "package:go_mystock/noyau/composants/squelette.dart";
import "package:go_mystock/noyau/constantes.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/theme/classe_de_largeur.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";

class EcranDesParametres extends ConsumerStatefulWidget {
  const EcranDesParametres({super.key});

  @override
  ConsumerState<EcranDesParametres> createState() => _EtatEcranDesParametres();
}

class _EtatEcranDesParametres extends ConsumerState<EcranDesParametres> {
  final TextEditingController _nom = TextEditingController();
  final TextEditingController _plafondCredit = TextEditingController();
  int? _delaiChoisi;
  bool _remplirPrixAuto = true;
  bool _notificationsActivees = true;
  bool _aRempliLeFormulaire = false;
  String? _erreurDeFormulaire;
  bool _estEnEnvoi = false;
  CompteCloud? _compteEnLigne;
  bool _verificationCompte = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(fournisseurControleurDesParametres.notifier).charger();
      _chargerCompteEnLigne();
      _chargerNotifications();
    });
  }

  Future<void> _chargerNotifications() async {
    final session = ref.read(fournisseurSession);
    if (session == null) {
      return;
    }
    final active = await ref
        .read(fournisseurServiceDeNotifications)
        .estActivee(session.boutiqueId);
    if (!mounted) {
      return;
    }
    setState(() => _notificationsActivees = active);
  }

  Future<void> _chargerCompteEnLigne() async {
    if (!ref.read(fournisseurSynchroActivee)) {
      return;
    }
    setState(() => _verificationCompte = true);
    final compte = await ref.read(fournisseurServiceAuthentificationCloud).compteActuel();
    if (!mounted) {
      return;
    }
    setState(() {
      _compteEnLigne = compte;
      _verificationCompte = false;
    });
  }

  Future<void> _deconnecterCompteEnLigne() async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (dialogue) => AlertDialog(
        title: const Text("Se déconnecter du compte en ligne ?"),
        content: const Text(
          "La sauvegarde en ligne sera arrêtée. La boutique reste sur ce téléphone.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogue).pop(false),
            child: const Text("Annuler"),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogue).pop(true),
            child: const Text("Se déconnecter"),
          ),
        ],
      ),
    );
    if (confirme != true || !mounted) {
      return;
    }
    await ref.read(fournisseurServiceAuthentificationCloud).deconnecter();
    if (!mounted) {
      return;
    }
    setState(() => _compteEnLigne = null);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Compte en ligne déconnecté. La boutique reste sur ce téléphone."),
      ),
    );
  }

  Future<void> _reconnecterCompteEnLigne() async {
    final emailControleur = TextEditingController();
    final mdpControleur = TextEditingController();
    String? erreurLocale;
    var masquer = true;
    var enCours = false;
    final reconnecte = await showDialog<bool>(
      context: context,
      builder: (dialogue) => StatefulBuilder(
        builder: (contexte, maj) {
          var iconeOeil = Icons.visibility_off;
          if (masquer) {
            iconeOeil = Icons.visibility;
          }
          VoidCallback? actionGoogle;
          VoidCallback? actionEmail;
          if (!enCours) {
            actionGoogle = () async {
              maj(() {
                enCours = true;
                erreurLocale = null;
              });
              final res = await ref
                  .read(fournisseurServiceAuthentificationCloud)
                  .connecterParGoogle();
              final issue = res.valeurOuNull;
              if (issue is ConnexionGoogleReussie) {
                if (contexte.mounted) {
                  Navigator.of(dialogue).pop(true);
                }
              } else if (issue is ConnexionGoogleAnnulee) {
                maj(() => enCours = false);
              } else {
                maj(() {
                  enCours = false;
                  erreurLocale = "Connexion Google impossible. Utilisez votre e-mail.";
                });
              }
            };
            actionEmail = () async {
              maj(() {
                enCours = true;
                erreurLocale = null;
              });
              final res = await ref
                  .read(fournisseurServiceAuthentificationCloud)
                  .connecterParEmail(
                    email: emailControleur.text,
                    motDePasse: mdpControleur.text,
                  );
              if (res.valeurOuNull != null) {
                if (contexte.mounted) {
                  Navigator.of(dialogue).pop(true);
                }
              } else {
                maj(() {
                  enCours = false;
                  erreurLocale = res.erreurOuNull?.message ?? "Connexion impossible. Réessayez.";
                });
              }
            };
          }
          return AlertDialog(
            title: const Text("Reconnecter le compte en ligne"),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: emailControleur,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: "Adresse e-mail"),
                  ),
                  const SizedBox(height: ESPACE_8),
                  TextField(
                    controller: mdpControleur,
                    obscureText: masquer,
                    decoration: InputDecoration(
                      labelText: "Mot de passe",
                      suffixIcon: IconButton(
                        icon: Icon(iconeOeil),
                        onPressed: () => maj(() => masquer = !masquer),
                      ),
                    ),
                  ),
                  if (erreurLocale != null) ...[
                    const SizedBox(height: ESPACE_8),
                    Text(erreurLocale!, style: const TextStyle(color: Colors.red)),
                  ],
                  const SizedBox(height: ESPACE_12),
                  OutlinedButton.icon(
                    onPressed: actionGoogle,
                    icon: const Icon(Icons.login),
                    label: const Text("Continuer avec Google"),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogue).pop(false),
                child: const Text("Annuler"),
              ),
              FilledButton(
                onPressed: actionEmail,
                child: const Text("Se connecter"),
              ),
            ],
          );
        },
      ),
    );
    emailControleur.dispose();
    mdpControleur.dispose();
    if (reconnecte == true && mounted) {
      await _chargerCompteEnLigne();
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Compte en ligne reconnecté.")),
      );
    }
  }

  @override
  void dispose() {
    _nom.dispose();
    _plafondCredit.dispose();
    super.dispose();
  }

  // le formulaire est rempli une seule fois : les frappes ne sont pas ecrasees ensuite
  void _remplir(ParametresDeBoutique parametres) {
    if (_aRempliLeFormulaire) {
      return;
    }
    _aRempliLeFormulaire = true;
    _nom.text = parametres.nomDeBoutique;
    _plafondCredit.text = "${parametres.plafondCreditParDefaut}";
    _delaiChoisi = parametres.delaiEnMinutes;
    _remplirPrixAuto = parametres.remplirPrixAutomatiquement;
  }

  Future<void> _enregistrer() async {
    final delai = _delaiChoisi;
    if (delai == null) {
      return;
    }
    final textePlafond = _plafondCredit.text.trim();
    var plafond = 0;
    if (textePlafond.isNotEmpty) {
      final parsed = int.tryParse(textePlafond);
      if (parsed == null || parsed < 0) {
        setState(() => _erreurDeFormulaire = "Le plafond de crédit doit être 0 ou plus.");
        return;
      }
      plafond = parsed;
    }
    setState(() {
      _erreurDeFormulaire = null;
      _estEnEnvoi = true;
    });
    final message = await ref.read(fournisseurControleurDesParametres.notifier).enregistrer(
      nomDeBoutique: _nom.text,
      delaiEnMinutes: delai,
      remplirPrixAutomatiquement: _remplirPrixAuto,
      plafondCreditParDefaut: plafond,
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _estEnEnvoi = false;
      _erreurDeFormulaire = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(fournisseurSession);
    if (session == null) {
      return const Scaffold(
        body: EtatVide(
          icone: NomIcone.cadenas,
          titre: "Connexion requise",
          message: "Connectez-vous pour voir les paramètres.",
        ),
      );
    }
    ref.listen<EtatDesParametres>(fournisseurControleurDesParametres, (_, nouveau) {
      final succes = nouveau.messageDeSucces;
      if (succes != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(succes)));
        ref.read(fournisseurControleurDesParametres.notifier).effacerMessages();
      }
    });
    final etat = ref.watch(fournisseurControleurDesParametres);
    final marge = ClasseDeLargeur.depuisLargeur(MediaQuery.sizeOf(context).width).margeEcran;
    return Scaffold(
      appBar: AppBar(title: const Text("Paramètres")),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(padding: EdgeInsets.all(marge), children: _contenu(etat)),
          ),
        ),
      ),
    );
  }

  List<Widget> _contenu(EtatDesParametres etat) {
    final message = etat.messageDErreur;
    if (message != null) {
      return [BandeauErreur(message: message)];
    }
    final parametres = etat.parametres;
    if (etat.estEnChargement || parametres == null) {
      return const [Squelette(hauteur: 56), SizedBox(height: ESPACE_12), Squelette(hauteur: 96)];
    }
    _remplir(parametres);
    final jetons = context.jetons;
    final erreur = _erreurDeFormulaire;
    return [
      TextField(
        controller: _nom,
        maxLength: LONGUEUR_NOM_DE_BOUTIQUE_MAXIMUM,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(labelText: "Nom de la boutique", counterText: ""),
      ),
      const SizedBox(height: ESPACE_24),
      Text(
        "Verrouillage automatique",
        style: JetonsTypographie.titre3.copyWith(color: jetons.texte),
      ),
      const SizedBox(height: ESPACE_4),
      Text(
        "Après ce temps sans toucher l'écran, le code est redemandé. "
        "Un délai court protège mieux la caisse.",
        style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
      ),
      const SizedBox(height: ESPACE_12),
      Wrap(
        spacing: ESPACE_8,
        runSpacing: ESPACE_8,
        children: [
          for (final minutes in DELAIS_DE_VERROUILLAGE_PROPOSES_EN_MINUTES)
            ChoiceChip(
              label: Text("$minutes min"),
              selected: minutes == _delaiChoisi,
              onSelected: (_) => setState(() => _delaiChoisi = minutes),
            ),
        ],
      ),
      const SizedBox(height: ESPACE_24),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(
          "Remplir le prix automatiquement",
          style: JetonsTypographie.titre3.copyWith(color: jetons.texte),
        ),
        subtitle: Text(
          "Propose le prix souhaité à l'ajout au panier. Désactivez si vos prix se négocient.",
          style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
        ),
        value: _remplirPrixAuto,
        onChanged: (valeur) => setState(() => _remplirPrixAuto = valeur),
      ),
      const SizedBox(height: ESPACE_12),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(
          "Notifications quotidiennes",
          style: JetonsTypographie.titre3.copyWith(color: jetons.texte),
        ),
        subtitle: Text(
          "Un résumé par jour au maximum (expirations, stock bas, inventaire).",
          style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
        ),
        value: _notificationsActivees,
        onChanged: (valeur) async {
          setState(() => _notificationsActivees = valeur);
          final session = ref.read(fournisseurSession);
          if (session != null) {
            await ref
                .read(fournisseurServiceDeNotifications)
                .definirActivee(session.boutiqueId, valeur);
          }
        },
      ),
      const SizedBox(height: ESPACE_12),
      TextField(
        controller: _plafondCredit,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(
          labelText: "Plafond de crédit par défaut (FCFA)",
          helperText: "Copié sur les nouveaux clients. 0 = code du gérant obligatoire.",
        ),
      ),
      const SizedBox(height: ESPACE_24),
      if (erreur != null) ...[BandeauErreur(message: erreur), const SizedBox(height: ESPACE_12)],
      BoutonPrincipal(
        libelle: "Enregistrer",
        icone: NomIcone.valider,
        estEnChargement: _estEnEnvoi,
        auClic: _enregistrer,
      ),
      if (ref.watch(fournisseurSynchroActivee)) ...[
        const SizedBox(height: ESPACE_24),
        const Divider(),
        const SizedBox(height: ESPACE_16),
        ..._blocCompteEnLigne(jetons),
      ],
    ];
  }

  List<Widget> _blocCompteEnLigne(JetonsCouleurs jetons) {
    final compte = _compteEnLigne;
    if (_verificationCompte) {
      return [
        Text("Compte en ligne", style: JetonsTypographie.titre3.copyWith(color: jetons.texte)),
        const SizedBox(height: ESPACE_8),
        const Squelette(hauteur: 48),
      ];
    }
    if (compte != null) {
      return [
        Text("Compte en ligne", style: JetonsTypographie.titre3.copyWith(color: jetons.texte)),
        const SizedBox(height: ESPACE_4),
        Text(
          "Connecté avec ${compte.email}",
          style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
        ),
        const SizedBox(height: ESPACE_12),
        OutlinedButton.icon(
          onPressed: _deconnecterCompteEnLigne,
          icon: const Icon(Icons.cloud_off_outlined),
          label: const Text("Se déconnecter du compte en ligne"),
        ),
      ];
    }
    return [
      Text("Compte en ligne", style: JetonsTypographie.titre3.copyWith(color: jetons.texte)),
      const SizedBox(height: ESPACE_4),
      Text(
        "Déconnecté. La boutique reste enregistrée sur ce téléphone.",
        style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
      ),
      const SizedBox(height: ESPACE_12),
      FilledButton.icon(
        onPressed: _reconnecterCompteEnLigne,
        icon: const Icon(Icons.cloud_done_outlined),
        label: const Text("Reconnecter le compte en ligne"),
      ),
    ];
  }
}
