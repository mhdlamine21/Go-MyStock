import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/journal/domaine/entites/entree_de_journal.dart";
import "package:go_mystock/fonctionnalites/journal/donnees/lecteur_de_journal.dart";
import "package:go_mystock/noyau/composants/bandeau_erreur.dart";
import "package:go_mystock/noyau/composants/etat_vide.dart";
import "package:go_mystock/noyau/composants/icone_go_mystock.dart";
import "package:go_mystock/noyau/composants/nom_icone.dart";
import "package:go_mystock/noyau/composants/squelette.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/theme/classe_de_largeur.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";

enum PeriodeDeJournal {
  tout("Tout"),
  aujourdHui("Jour"),
  septJours("7 jours"),
  trenteJours("30 jours");

  const PeriodeDeJournal(this.libelle);

  final String libelle;
}

class EcranDuJournal extends ConsumerStatefulWidget {
  const EcranDuJournal({super.key});

  @override
  ConsumerState<EcranDuJournal> createState() => _EtatEcranDuJournal();
}

class _EtatEcranDuJournal extends ConsumerState<EcranDuJournal> {
  TypeDEntreeJournal? _type;
  PeriodeDeJournal _periode = PeriodeDeJournal.septJours;
  String? _utilisateurId;

  bool _chargement = true;
  String? _erreur;
  List<EntreeDeJournal> _entrees = const [];
  List<PersonneDuJournal> _personnes = const [];

  @override
  void initState() {
    super.initState();
    Future.microtask(_charger);
  }

  DateTime? _debutDePeriode() {
    final maintenant = ref.read(fournisseurHorloge).maintenant().toLocal();
    final debutDuJour = DateTime(maintenant.year, maintenant.month, maintenant.day);
    switch (_periode) {
      case PeriodeDeJournal.tout:
        return null;
      case PeriodeDeJournal.aujourdHui:
        return debutDuJour.toUtc();
      case PeriodeDeJournal.septJours:
        return debutDuJour.subtract(const Duration(days: 6)).toUtc();
      case PeriodeDeJournal.trenteJours:
        return debutDuJour.subtract(const Duration(days: 29)).toUtc();
    }
  }

  Future<void> _charger() async {
    final session = ref.read(fournisseurSession);
    if (session == null || session.role != Role.gerant) {
      setState(() {
        _chargement = false;
        _entrees = const [];
      });
      return;
    }
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    try {
      final lecteur = LecteurDeJournal(ref.read(fournisseurBaseLocale));
      final filtre = FiltreDeJournal(
        type: _type,
        debut: _debutDePeriode(),
        utilisateurId: _utilisateurId,
      );
      final personnes = await lecteur.listerPersonnes(
        boutiqueId: session.boutiqueId,
        role: session.role,
      );
      final entrees = await lecteur.lire(
        boutiqueId: session.boutiqueId,
        role: session.role,
        filtre: filtre,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _personnes = personnes;
        _entrees = entrees ?? const [];
        _chargement = false;
      });
    } on Object {
      if (!mounted) {
        return;
      }
      setState(() {
        _erreur = "Impossible de charger le journal. Réessayez.";
        _chargement = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(fournisseurSession);
    if (session == null || session.role != Role.gerant) {
      return Scaffold(
        appBar: AppBar(title: const Text("Journal d'activité")),
        body: const EtatVide(
          icone: NomIcone.cadenas,
          titre: "Réservé au gérant",
          message: "Seul le gérant peut consulter le journal d'activité.",
        ),
      );
    }

    final marge = ClasseDeLargeur.depuisLargeur(MediaQuery.sizeOf(context).width).margeEcran;
    return Scaffold(
      appBar: AppBar(title: const Text("Journal d'activité")),
      body: ListView(
        padding: EdgeInsets.all(marge),
        children: [
          SegmentedButton<PeriodeDeJournal>(
            segments: [
              for (final option in PeriodeDeJournal.values)
                ButtonSegment(value: option, label: Text(option.libelle)),
            ],
            selected: {_periode},
            onSelectionChanged: (choix) {
              setState(() => _periode = choix.first);
              _charger();
            },
          ),
          const SizedBox(height: ESPACE_12),
          DropdownButtonFormField<TypeDEntreeJournal?>(
            key: ValueKey("type-${_type?.name ?? "tous"}"),
            initialValue: _type,
            isExpanded: true,
            decoration: const InputDecoration(labelText: "Type d'action"),
            items: [
              const DropdownMenuItem<TypeDEntreeJournal?>(
                value: null,
                child: Text("Tous les types"),
              ),
              for (final option in TypeDEntreeJournal.values)
                DropdownMenuItem<TypeDEntreeJournal?>(
                  value: option,
                  child: Text(option.libelle),
                ),
            ],
            onChanged: (valeur) {
              setState(() => _type = valeur);
              _charger();
            },
          ),
          const SizedBox(height: ESPACE_12),
          DropdownButtonFormField<String?>(
            key: ValueKey("personne-${_utilisateurId ?? "toutes"}-${_personnes.length}"),
            initialValue: _utilisateurId,
            isExpanded: true,
            decoration: const InputDecoration(labelText: "Personne"),
            items: [
              const DropdownMenuItem<String?>(
                value: null,
                child: Text("Toutes les personnes"),
              ),
              for (final personne in _personnes)
                DropdownMenuItem<String?>(
                  value: personne.id,
                  child: Text(personne.nom),
                ),
            ],
            onChanged: (valeur) {
              setState(() => _utilisateurId = valeur);
              _charger();
            },
          ),
          const SizedBox(height: ESPACE_16),
          ..._contenu(),
        ],
      ),
    );
  }

  List<Widget> _contenu() {
    if (_erreur != null) {
      return [BandeauErreur(message: _erreur!)];
    }
    if (_chargement) {
      return const [
        Squelette(hauteur: 72),
        SizedBox(height: ESPACE_8),
        Squelette(hauteur: 72),
        SizedBox(height: ESPACE_8),
        Squelette(hauteur: 72),
      ];
    }
    if (_entrees.isEmpty) {
      return const [
        EtatVide(
          icone: NomIcone.horloge,
          titre: "Aucune action",
          message: "Aucune entrée ne correspond aux filtres choisis.",
        ),
      ];
    }
    return [
      for (final entree in _entrees) ...[
        _TuileDeJournal(entree: entree),
        const SizedBox(height: ESPACE_8),
      ],
    ];
  }
}

class _TuileDeJournal extends StatelessWidget {
  const _TuileDeJournal({required this.entree});

  final EntreeDeJournal entree;

  NomIcone _icone(TypeDEntreeJournal type) {
    switch (type) {
      case TypeDEntreeJournal.produitAjoute:
        return NomIcone.produits;
      case TypeDEntreeJournal.prixChange:
        return NomIcone.etiquette;
      case TypeDEntreeJournal.entreeDeStock:
        return NomIcone.reception;
      case TypeDEntreeJournal.vente:
        return NomIcone.vente;
      case TypeDEntreeJournal.perte:
        return NomIcone.perte;
      case TypeDEntreeJournal.paiement:
        return NomIcone.especes;
    }
  }

  String _dateEtHeure(DateTime instant) {
    final local = instant.toLocal();
    final jour = local.day.toString().padLeft(2, "0");
    final mois = local.month.toString().padLeft(2, "0");
    final heure = local.hour.toString().padLeft(2, "0");
    final minute = local.minute.toString().padLeft(2, "0");
    return "$jour/$mois/${local.year} à $heure:$minute";
  }

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    return Container(
      constraints: const BoxConstraints(minHeight: 72),
      padding: const EdgeInsets.all(ESPACE_12),
      decoration: BoxDecoration(
        color: jetons.surface,
        borderRadius: BorderRadius.circular(RAYON_CARTE),
        border: Border.all(color: jetons.bordure),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: ESPACE_4),
            child: IconeGoMyStock(_icone(entree.type), couleur: jetons.primaireTexte),
          ),
          const SizedBox(width: ESPACE_12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entree.type.libelle,
                  style: JetonsTypographie.corpsPetit.copyWith(color: jetons.primaireTexte),
                ),
                const SizedBox(height: ESPACE_4),
                Text(
                  entree.libelle,
                  style: JetonsTypographie.titre3.copyWith(color: jetons.texte),
                ),
                Text(
                  entree.detail,
                  style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texte),
                ),
                const SizedBox(height: ESPACE_4),
                Text(
                  "${entree.personne} · ${_dateEtHeure(entree.horodatage)}",
                  style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
