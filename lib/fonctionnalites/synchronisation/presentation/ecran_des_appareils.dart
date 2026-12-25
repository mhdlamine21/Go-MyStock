import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/authentification/presentation/libelles_de_role.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/passerelle_d_identite.dart";
import "package:go_mystock/fonctionnalites/synchronisation/presentation/controleur_des_appareils.dart";
import "package:go_mystock/fonctionnalites/synchronisation/presentation/etat_des_appareils.dart";
import "package:go_mystock/noyau/composants/bandeau_erreur.dart";
import "package:go_mystock/noyau/composants/bouton_principal.dart";
import "package:go_mystock/noyau/composants/etat_vide.dart";
import "package:go_mystock/noyau/composants/nom_icone.dart";
import "package:go_mystock/noyau/composants/squelette.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/theme/classe_de_largeur.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";

// reserve au gerant : relier la boutique au serveur, inviter un telephone, revoquer un appareil
class EcranDesAppareils extends ConsumerStatefulWidget {
  const EcranDesAppareils({super.key});

  @override
  ConsumerState<EcranDesAppareils> createState() => _EtatEcranDesAppareils();
}

class _EtatEcranDesAppareils extends ConsumerState<EcranDesAppareils> {
  final TextEditingController _courriel = TextEditingController();
  final TextEditingController _motDePasse = TextEditingController();
  bool _estNouveauCompte = true;
  bool _estEnConnexion = false;
  String? _erreurDeConnexion;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(fournisseurControleurDesAppareils.notifier).charger());
  }

  @override
  void dispose() {
    _courriel.dispose();
    _motDePasse.dispose();
    super.dispose();
  }

  Future<void> _connecter() async {
    setState(() {
      _erreurDeConnexion = null;
      _estEnConnexion = true;
    });
    final message = await ref.read(fournisseurControleurDesAppareils.notifier).connecter(
      courriel: _courriel.text,
      motDePasse: _motDePasse.text,
      estNouveauCompte: _estNouveauCompte,
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _estEnConnexion = false;
      _erreurDeConnexion = message;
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
          message: "Connectez-vous pour gérer les appareils.",
        ),
      );
    }
    final etat = ref.watch(fournisseurControleurDesAppareils);
    final estRelie = ref.watch(fournisseurSynchroActivee);
    final marge = ClasseDeLargeur.depuisLargeur(MediaQuery.sizeOf(context).width).margeEcran;
    return Scaffold(
      appBar: AppBar(title: const Text("Appareils")),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(padding: EdgeInsets.all(marge), children: _contenu(etat, estRelie)),
          ),
        ),
      ),
    );
  }

  List<Widget> _contenu(EtatDesAppareils etat, bool estRelie) {
    if (!estRelie) {
      return _formulaireDeConnexion();
    }
    final erreur = etat.messageDErreur;
    final invitation = etat.invitation;
    return [
      if (erreur != null) ...[BandeauErreur(message: erreur), const SizedBox(height: ESPACE_12)],
      if (invitation != null) ...[
        _CarteDInvitation(
          invitation: invitation,
          auFermer: ref.read(fournisseurControleurDesAppareils.notifier).fermerLInvitation,
        ),
        const SizedBox(height: ESPACE_16),
      ],
      _titre("Inviter un téléphone"),
      const SizedBox(height: ESPACE_4),
      _doux(
        "Le code est valable 15 minutes et ne sert qu'une fois. "
        "Il fixe le rôle maximal du téléphone.",
      ),
      const SizedBox(height: ESPACE_12),
      Wrap(
        spacing: ESPACE_8,
        runSpacing: ESPACE_8,
        children: [
          for (final role in Role.values)
            OutlinedButton(
              onPressed: () => ref.read(fournisseurControleurDesAppareils.notifier).inviter(role),
              child: Text(LibellesDeRole.pour(role)),
            ),
        ],
      ),
      const SizedBox(height: ESPACE_24),
      _titre("Appareils de la boutique"),
      const SizedBox(height: ESPACE_8),
      ..._liste(etat),
    ];
  }

  List<Widget> _liste(EtatDesAppareils etat) {
    if (etat.estEnChargement) {
      return const [Squelette(hauteur: 56), SizedBox(height: ESPACE_8), Squelette(hauteur: 56)];
    }
    if (etat.appareils.isEmpty) {
      return [_doux("Aucun appareil pour le moment.")];
    }
    return [
      for (final appareil in etat.appareils)
        _TuileDAppareil(
          appareil: appareil,
          auRevoquer: () => _confirmerLaRevocation(appareil),
        ),
    ];
  }

  Future<void> _confirmerLaRevocation(AppareilDeLaBoutique appareil) async {
    final estConfirme = await showDialog<bool>(
      context: context,
      builder: (contexte) => AlertDialog(
        title: const Text("Révoquer cet appareil ?"),
        content: Text(
          "${appareil.nom} ne pourra plus envoyer ni recevoir de données. "
          "Ses ventes déjà synchronisées restent.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(contexte).pop(false),
            child: const Text("Annuler"),
          ),
          FilledButton(
            onPressed: () => Navigator.of(contexte).pop(true),
            child: const Text("Révoquer"),
          ),
        ],
      ),
    );
    if (estConfirme != true || !mounted) {
      return;
    }
    await ref.read(fournisseurControleurDesAppareils.notifier).revoquer(appareil.id);
  }

  List<Widget> _formulaireDeConnexion() {
    final erreur = _erreurDeConnexion;
    return [
      _titre("Relier la boutique au serveur"),
      const SizedBox(height: ESPACE_4),
      _doux(
        "Un compte permet de partager le catalogue et les ventes entre téléphones, "
        "et de retrouver vos données si le téléphone est perdu. "
        "Votre code de caisse ne quitte jamais le téléphone.",
      ),
      const SizedBox(height: ESPACE_16),
      SegmentedButton<bool>(
        segments: const [
          ButtonSegment<bool>(value: true, label: Text("Nouveau compte")),
          ButtonSegment<bool>(value: false, label: Text("J'ai déjà un compte")),
        ],
        selected: {_estNouveauCompte},
        onSelectionChanged: (choix) => setState(() => _estNouveauCompte = choix.first),
      ),
      const SizedBox(height: ESPACE_16),
      TextField(
        controller: _courriel,
        keyboardType: TextInputType.emailAddress,
        autofillHints: const [AutofillHints.email],
        decoration: const InputDecoration(labelText: "Courriel"),
      ),
      const SizedBox(height: ESPACE_12),
      TextField(
        controller: _motDePasse,
        obscureText: true,
        autofillHints: const [AutofillHints.password],
        decoration: const InputDecoration(labelText: "Mot de passe"),
      ),
      const SizedBox(height: ESPACE_24),
      if (erreur != null) ...[BandeauErreur(message: erreur), const SizedBox(height: ESPACE_12)],
      BoutonPrincipal(
        libelle: "Relier la boutique",
        icone: NomIcone.nuage,
        estEnChargement: _estEnConnexion,
        auClic: _connecter,
      ),
    ];
  }

  Widget _titre(String texte) {
    return Text(texte, style: JetonsTypographie.titre3.copyWith(color: context.jetons.texte));
  }

  Widget _doux(String texte) {
    return Text(
      texte,
      style: JetonsTypographie.corpsPetit.copyWith(color: context.jetons.texteDoux),
    );
  }
}

class _CarteDInvitation extends StatelessWidget {
  const _CarteDInvitation({required this.invitation, required this.auFermer});

  final CodeDEnrolement invitation;
  final VoidCallback auFermer;

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    final code = "${invitation.code.substring(0, 4)} ${invitation.code.substring(4)}";
    final heure = TimeOfDay.fromDateTime(invitation.expireLe.toLocal()).format(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(ESPACE_16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Code d'invitation",
              style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
            ),
            const SizedBox(height: ESPACE_4),
            SelectableText(
              code,
              style: JetonsTypographie.titre1.copyWith(color: jetons.texte, letterSpacing: 4),
            ),
            const SizedBox(height: ESPACE_4),
            Text(
              "Valable jusqu'à $heure. Donnez-le en main propre.",
              style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
            ),
            const SizedBox(height: ESPACE_12),
            Row(
              children: [
                TextButton(
                  onPressed: () => Clipboard.setData(ClipboardData(text: invitation.code)),
                  child: const Text("Copier"),
                ),
                TextButton(onPressed: auFermer, child: const Text("Masquer")),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TuileDAppareil extends StatelessWidget {
  const _TuileDAppareil({required this.appareil, required this.auRevoquer});

  final AppareilDeLaBoutique appareil;
  final VoidCallback auRevoquer;

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    var detail = LibellesDeRole.pour(appareil.role);
    Widget? action = TextButton(onPressed: auRevoquer, child: const Text("Révoquer"));
    if (appareil.estRevoque) {
      detail = "$detail · révoqué";
      action = null;
    }
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(appareil.nom),
      subtitle: Text(
        detail,
        style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
      ),
      trailing: action,
    );
  }
}
