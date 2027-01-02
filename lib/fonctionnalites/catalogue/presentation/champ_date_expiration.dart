import "package:flutter/material.dart";

import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";

enum ModeDateExpiration {
  dateComplete("Date complète"),
  moisEtAnnee("Mois et année");

  const ModeDateExpiration(this.libelle);

  final String libelle;
}

const List<String> NOMS_DES_MOIS = [
  "Janvier",
  "Février",
  "Mars",
  "Avril",
  "Mai",
  "Juin",
  "Juillet",
  "Août",
  "Septembre",
  "Octobre",
  "Novembre",
  "Décembre",
];

// calcule le dernier jour d'un mois donne (gere les annees bissextiles)
DateCalendaire finDuMois(int annee, int mois) {
  final dernierJour = DateTime(annee, mois + 1, 0).day;
  return DateCalendaire(annee, mois, dernierJour);
}

// selection de date sans saisie clavier : calendrier ou deux listes (mois + annee)
class ChampDateExpiration extends StatefulWidget {
  const ChampDateExpiration({
    super.key,
    required this.libelle,
    required this.valeur,
    required this.obligatoire,
    required this.surChangement,
    this.erreur,
  });

  final String libelle;
  final DateCalendaire? valeur;
  final bool obligatoire;
  final ValueChanged<DateCalendaire?> surChangement;
  final String? erreur;

  @override
  State<ChampDateExpiration> createState() => _EtatChampDateExpiration();
}

class _EtatChampDateExpiration extends State<ChampDateExpiration> {
  ModeDateExpiration _mode = ModeDateExpiration.dateComplete;
  int? _mois;
  int? _annee;

  @override
  void initState() {
    super.initState();
    final valeur = widget.valeur;
    if (valeur != null) {
      _mois = valeur.mois;
      _annee = valeur.annee;
    }
  }

  Future<void> _choisirAuCalendrier() async {
    final maintenant = DateTime.now();
    var initiale = DateTime(maintenant.year, maintenant.month, maintenant.day);
    final existante = widget.valeur;
    if (existante != null) {
      final candidate = DateTime(existante.annee, existante.mois, existante.jour);
      if (!candidate.isBefore(initiale)) {
        initiale = candidate;
      }
    }
    final choisie = await showDatePicker(
      context: context,
      initialDate: initiale,
      firstDate: DateTime(maintenant.year, maintenant.month, maintenant.day),
      lastDate: DateTime(maintenant.year + 15, 12, 31),
      helpText: widget.libelle,
      cancelText: "Annuler",
      confirmText: "Choisir",
    );
    if (choisie == null) {
      return;
    }
    final date = DateCalendaire(choisie.year, choisie.month, choisie.day);
    setState(() {
      _mois = date.mois;
      _annee = date.annee;
    });
    widget.surChangement(date);
  }

  void _changerMode(ModeDateExpiration mode) {
    setState(() => _mode = mode);
    if (mode == ModeDateExpiration.moisEtAnnee) {
      final mois = _mois;
      final annee = _annee;
      if (mois != null && annee != null) {
        widget.surChangement(finDuMois(annee, mois));
      }
    }
  }

  void _appliquerMoisAnnee(int? mois, int? annee) {
    setState(() {
      _mois = mois;
      _annee = annee;
    });
    if (mois != null && annee != null) {
      widget.surChangement(finDuMois(annee, mois));
    } else {
      widget.surChangement(null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final anneeActuelle = DateTime.now().year;
    final annees = [for (var i = 0; i <= 10; i++) anneeActuelle + i];
    final texteValeur = widget.valeur?.formaterFrancais() ?? "Choisir une date";
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(widget.libelle, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: ESPACE_8),
        Wrap(
          spacing: ESPACE_8,
          children: [
            for (final option in ModeDateExpiration.values)
              ChoiceChip(
                label: Text(option.libelle),
                selected: _mode == option,
                onSelected: (_) => _changerMode(option),
              ),
          ],
        ),
        const SizedBox(height: ESPACE_8),
        if (_mode == ModeDateExpiration.dateComplete)
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _choisirAuCalendrier,
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: Text(texteValeur),
                ),
              ),
              if (!widget.obligatoire && widget.valeur != null)
                IconButton(
                  tooltip: "Retirer la date",
                  onPressed: () {
                    setState(() {
                      _mois = null;
                      _annee = null;
                    });
                    widget.surChangement(null);
                  },
                  icon: const Icon(Icons.clear),
                ),
            ],
          ),
        if (_mode == ModeDateExpiration.moisEtAnnee)
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<int>(
                  key: ValueKey("mois-${_mois ?? 0}"),
                  initialValue: _mois,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: "Mois"),
                  items: [
                    for (var i = 0; i < NOMS_DES_MOIS.length; i++)
                      DropdownMenuItem(value: i + 1, child: Text(NOMS_DES_MOIS[i])),
                  ],
                  onChanged: (valeur) => _appliquerMoisAnnee(valeur, _annee),
                ),
              ),
              const SizedBox(width: ESPACE_8),
              Expanded(
                child: DropdownButtonFormField<int>(
                  key: ValueKey("annee-${_annee ?? 0}"),
                  initialValue: _annee,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: "Année"),
                  items: [
                    for (final an in annees)
                      DropdownMenuItem(value: an, child: Text("$an")),
                  ],
                  onChanged: (valeur) => _appliquerMoisAnnee(_mois, valeur),
                ),
              ),
            ],
          ),
        if (_mode == ModeDateExpiration.moisEtAnnee && widget.valeur != null) ...[
          const SizedBox(height: ESPACE_4),
          Text(
            "Dernier jour retenu : ${widget.valeur!.formaterFrancais()}",
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
        if (widget.erreur != null) ...[
          const SizedBox(height: ESPACE_4),
          Text(
            widget.erreur!,
            style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 12),
          ),
        ],
      ],
    );
  }
}
