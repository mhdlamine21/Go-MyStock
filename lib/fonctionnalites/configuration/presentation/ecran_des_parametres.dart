import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/configuration/domaine/entites/parametres_de_boutique.dart";
import "package:go_mystock/fonctionnalites/configuration/presentation/controleur_des_parametres.dart";
import "package:go_mystock/fonctionnalites/configuration/presentation/etat_des_parametres.dart";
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
  int? _delaiChoisi;
  bool _remplirPrixAuto = true;
  bool _aRempliLeFormulaire = false;
  String? _erreurDeFormulaire;
  bool _estEnEnvoi = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(fournisseurControleurDesParametres.notifier).charger());
  }

  @override
  void dispose() {
    _nom.dispose();
    super.dispose();
  }

  // le formulaire est rempli une seule fois : les frappes ne sont pas ecrasees ensuite
  void _remplir(ParametresDeBoutique parametres) {
    if (_aRempliLeFormulaire) {
      return;
    }
    _aRempliLeFormulaire = true;
    _nom.text = parametres.nomDeBoutique;
    _delaiChoisi = parametres.delaiEnMinutes;
    _remplirPrixAuto = parametres.remplirPrixAutomatiquement;
  }

  Future<void> _enregistrer() async {
    final delai = _delaiChoisi;
    if (delai == null) {
      return;
    }
    setState(() {
      _erreurDeFormulaire = null;
      _estEnEnvoi = true;
    });
    final message = await ref.read(fournisseurControleurDesParametres.notifier).enregistrer(
      nomDeBoutique: _nom.text,
      delaiEnMinutes: delai,
      remplirPrixAutomatiquement: _remplirPrixAuto,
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
      const SizedBox(height: ESPACE_24),
      if (erreur != null) ...[BandeauErreur(message: erreur), const SizedBox(height: ESPACE_12)],
      BoutonPrincipal(
        libelle: "Enregistrer",
        icone: NomIcone.valider,
        estEnChargement: _estEnEnvoi,
        auClic: _enregistrer,
      ),
    ];
  }
}
