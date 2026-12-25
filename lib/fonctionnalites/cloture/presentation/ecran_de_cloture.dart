import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/cloture/domaine/entites/apercu_de_cloture.dart";
import "package:go_mystock/fonctionnalites/cloture/domaine/entites/cloture_de_caisse.dart";
import "package:go_mystock/fonctionnalites/cloture/presentation/controleur_de_cloture.dart";
import "package:go_mystock/fonctionnalites/cloture/presentation/etat_de_cloture.dart";
import "package:go_mystock/fonctionnalites/cloture/presentation/formatage_de_cloture.dart";
import "package:go_mystock/fonctionnalites/ventes/presentation/composants_de_caisse.dart";
import "package:go_mystock/fonctionnalites/ventes/presentation/formatage_d_historique.dart";
import "package:go_mystock/noyau/composants/bandeau_erreur.dart";
import "package:go_mystock/noyau/composants/bouton_principal.dart";
import "package:go_mystock/noyau/composants/etat_vide.dart";
import "package:go_mystock/noyau/composants/nom_icone.dart";
import "package:go_mystock/noyau/composants/squelette.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/theme/classe_de_largeur.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";
import "package:go_mystock/noyau/types/montant.dart";

// fin de journee : le vendeur compte le tiroir, l'ecran dit tout de suite s'il y a un ecart
class EcranDeCloture extends ConsumerStatefulWidget {
  const EcranDeCloture({super.key});

  @override
  ConsumerState<EcranDeCloture> createState() => _EtatEcranDeCloture();
}

class _EtatEcranDeCloture extends ConsumerState<EcranDeCloture> {
  final TextEditingController _fond = TextEditingController();
  final TextEditingController _comptees = TextEditingController();
  final TextEditingController _note = TextEditingController();
  String? _erreurDeFormulaire;
  bool _estEnEnvoi = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(fournisseurControleurDeCloture.notifier).charger());
  }

  @override
  void dispose() {
    _fond.dispose();
    _comptees.dispose();
    _note.dispose();
    super.dispose();
  }

  Montant? get _fondSaisi => FormatageDeCloture.lireMontant(_fond.text);

  Montant? get _compteesSaisies => FormatageDeCloture.lireMontant(_comptees.text);

  Future<void> _cloturer() async {
    final fond = _fondSaisi;
    final comptees = _compteesSaisies;
    if (fond == null || comptees == null) {
      setState(() => _erreurDeFormulaire = "Saisissez des montants en chiffres");
      return;
    }
    if (_comptees.text.trim().isEmpty) {
      setState(() => _erreurDeFormulaire = "Indiquez l'argent compté dans le tiroir");
      return;
    }
    setState(() {
      _erreurDeFormulaire = null;
      _estEnEnvoi = true;
    });
    final message = await ref.read(fournisseurControleurDeCloture.notifier).cloturer(
      fondDeCaisse: fond,
      especesComptees: comptees,
      note: _note.text,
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
          message: "Connectez-vous pour clôturer la caisse.",
        ),
      );
    }
    ref.listen<EtatDeCloture>(fournisseurControleurDeCloture, (_, nouveau) {
      final succes = nouveau.messageDeSucces;
      if (succes != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(succes)));
        ref.read(fournisseurControleurDeCloture.notifier).effacerMessages();
      }
    });
    final etat = ref.watch(fournisseurControleurDeCloture);
    final marge = ClasseDeLargeur.depuisLargeur(MediaQuery.sizeOf(context).width).margeEcran;
    return Scaffold(
      appBar: AppBar(title: const Text("Clôture de caisse")),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: EdgeInsets.all(marge),
              children: _contenu(etat),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _contenu(EtatDeCloture etat) {
    final message = etat.messageDErreur;
    if (message != null) {
      return [BandeauErreur(message: message)];
    }
    final apercu = etat.apercu;
    if (etat.estEnChargement || apercu == null) {
      return const [Squelette(hauteur: 96), SizedBox(height: ESPACE_12), Squelette(hauteur: 96)];
    }
    final derniere = etat.derniereCloture;
    return [
      if (derniere != null) ...[
        _carteDeDerniereCloture(derniere),
        const SizedBox(height: ESPACE_16),
      ],
      ..._resumeDesVentes(apercu),
      const SizedBox(height: ESPACE_24),
      ..._formulaire(apercu),
    ];
  }

  List<Widget> _resumeDesVentes(ApercuDeCloture apercu) {
    final jetons = context.jetons;
    return [
      Text(
        "Ventes du ${apercu.jour.formaterFrancais()}",
        style: JetonsTypographie.titre2.copyWith(color: jetons.texte),
      ),
      const SizedBox(height: ESPACE_8),
      _ligne("Total des ventes", apercu.totalDesVentes.formater()),
      for (final ligne in apercu.parMode)
        _ligne(SelecteurDeModeDePaiement.libelle(ligne.mode), ligne.total.formater()),
      if (apercu.nombreDeVentes == 0)
        Text(
          "Aucune vente aujourd'hui.",
          style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
        ),
      if (apercu.nombreAnnulees > 0)
        Text(
          "${apercu.nombreAnnulees} vente(s) annulée(s) pour ${apercu.totalAnnule.formater()}, "
          "non comptées.",
          style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
        ),
    ];
  }

  List<Widget> _formulaire(ApercuDeCloture apercu) {
    final jetons = context.jetons;
    final fond = _fondSaisi ?? Montant.zero;
    final attendues = apercu.especesAttendues(fond);
    final comptees = _compteesSaisies;
    final aSaisiLeCompte = _comptees.text.trim().isNotEmpty && comptees != null;
    final erreur = _erreurDeFormulaire;
    return [
      Text("Compter le tiroir", style: JetonsTypographie.titre2.copyWith(color: jetons.texte)),
      const SizedBox(height: ESPACE_12),
      _champDeMontant(_fond, "Fond de caisse au départ (optionnel)"),
      const SizedBox(height: ESPACE_12),
      _ligne("Espèces attendues", attendues.formater()),
      const SizedBox(height: ESPACE_12),
      _champDeMontant(_comptees, "Espèces comptées"),
      if (aSaisiLeCompte) ...[
        const SizedBox(height: ESPACE_12),
        Text(
          FormatageDeCloture.ecart(comptees - attendues),
          style: JetonsTypographie.titre3.copyWith(color: _couleurDeLEcart(comptees - attendues)),
        ),
      ],
      const SizedBox(height: ESPACE_12),
      TextField(
        controller: _note,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(labelText: "Note (optionnel)"),
      ),
      const SizedBox(height: ESPACE_16),
      if (erreur != null) ...[BandeauErreur(message: erreur), const SizedBox(height: ESPACE_12)],
      BoutonPrincipal(
        libelle: "Clôturer la caisse",
        icone: NomIcone.valider,
        estEnChargement: _estEnEnvoi,
        auClic: _cloturer,
      ),
    ];
  }

  Color _couleurDeLEcart(Montant ecart) {
    final jetons = context.jetons;
    if (ecart.francs == 0) {
      return jetons.succes;
    }
    return jetons.avertissement;
  }

  Widget _champDeMontant(TextEditingController controleur, String libelle) {
    return TextField(
      controller: controleur,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(labelText: libelle, suffixText: "F"),
      onChanged: (_) => setState(() => _erreurDeFormulaire = null),
    );
  }

  Widget _carteDeDerniereCloture(ClotureDeCaisse cloture) {
    final jetons = context.jetons;
    return Container(
      padding: const EdgeInsets.all(ESPACE_12),
      decoration: BoxDecoration(
        color: jetons.surface,
        borderRadius: BorderRadius.circular(RAYON_CARTE),
        border: Border.all(color: jetons.bordure),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Dernière clôture à ${FormatageDHistorique.heure(cloture.creeLe)}",
            style: JetonsTypographie.titre3.copyWith(color: jetons.texte),
          ),
          Text(
            FormatageDeCloture.ecart(cloture.ecart),
            style: JetonsTypographie.corps.copyWith(color: _couleurDeLEcart(cloture.ecart)),
          ),
          Text(
            "Comptées ${cloture.especesComptees.formater()} pour "
            "${cloture.especesAttendues.formater()} attendues",
            style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
          ),
        ],
      ),
    );
  }

  Widget _ligne(String gauche, String droite) {
    final jetons = context.jetons;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: CIBLE_MINIMUM),
      child: Row(
        children: [
          Expanded(
            child: Text(gauche, style: JetonsTypographie.corps.copyWith(color: jetons.texte)),
          ),
          const SizedBox(width: ESPACE_8),
          Text(droite, style: JetonsTypographie.titre3.copyWith(color: jetons.texte)),
        ],
      ),
    );
  }
}
