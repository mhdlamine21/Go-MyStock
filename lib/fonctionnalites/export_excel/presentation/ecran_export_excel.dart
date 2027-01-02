import "package:file_picker/file_picker.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/export_excel/domaine/entites/options_export_excel.dart";
import "package:go_mystock/fonctionnalites/export_excel/donnees/generateur_xlsx.dart";
import "package:go_mystock/fonctionnalites/export_excel/donnees/lecteur_donnees_export.dart";
import "package:go_mystock/noyau/composants/bandeau_erreur.dart";
import "package:go_mystock/noyau/composants/bouton_principal.dart";
import "package:go_mystock/noyau/composants/etat_vide.dart";
import "package:go_mystock/noyau/composants/nom_icone.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/securite/garde_verrouillage.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";

// ecran d'export Excel (.xlsx) reserve strictement au gerant
class EcranExportExcel extends ConsumerStatefulWidget {
  const EcranExportExcel({super.key});

  @override
  ConsumerState<EcranExportExcel> createState() => _EtatEcranExportExcel();
}

class _EtatEcranExportExcel extends ConsumerState<EcranExportExcel> {
  final Set<TypeDonneeExport> _types = {
    TypeDonneeExport.ventes,
    TypeDonneeExport.benefices,
    TypeDonneeExport.pertes,
    TypeDonneeExport.dettes,
  };
  late DateCalendaire _debut;
  late DateCalendaire _fin;
  String? _utilisateurId;
  String? _utilisateurNom;
  final TextEditingController _categorie = TextEditingController();
  final TextEditingController _client = TextEditingController();
  List<({String id, String nom})> _personnes = const [];
  bool _enCours = false;
  String? _erreur;

  @override
  void initState() {
    super.initState();
    final auj = ref.read(fournisseurHorloge).aujourdhui();
    _fin = auj;
    _debut = auj.ajouterJours(-30);
    Future.microtask(_chargerPersonnes);
  }

  @override
  void dispose() {
    _categorie.dispose();
    _client.dispose();
    super.dispose();
  }

  Future<void> _chargerPersonnes() async {
    final session = ref.read(fournisseurSession);
    if (session == null) {
      return;
    }
    final liste = await ref.read(fournisseurDepotDUtilisateurs).listerActifs(session.boutiqueId);
    if (!mounted) {
      return;
    }
    setState(() {
      _personnes = [for (final u in liste) (id: u.id, nom: u.nom)];
    });
  }

  Future<void> _choisirDate({required bool estDebut}) async {
    var actuelle = _fin;
    var texteAide = "Date de fin";
    if (estDebut) {
      actuelle = _debut;
      texteAide = "Date de début";
    }
    final choisie = await showDatePicker(
      context: context,
      initialDate: DateTime(actuelle.annee, actuelle.mois, actuelle.jour),
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      helpText: texteAide,
      cancelText: "Annuler",
      confirmText: "Choisir",
    );
    if (choisie == null) {
      return;
    }
    setState(() {
      final date = DateCalendaire.depuis(choisie);
      if (estDebut) {
        _debut = date;
      } else {
        _fin = date;
      }
    });
  }

  Future<void> _exporter() async {
    final session = ref.read(fournisseurSession);
    if (session == null || _enCours) {
      return;
    }
    setState(() {
      _enCours = true;
      _erreur = null;
    });
    final filtres = FiltresExportExcel(
      types: Set<TypeDonneeExport>.from(_types),
      debut: _debut,
      fin: _fin,
      utilisateurId: _utilisateurId,
      utilisateurNom: _utilisateurNom,
      categorie: _categorie.text.trim(),
      clientNom: _client.text.trim(),
    );
    final res = await ref.read(fournisseurLecteurDonneesExport).charger(
          boutiqueId: session.boutiqueId,
          role: session.role,
          filtres: filtres,
        );
    final feuilles = res.valeurOuNull;
    if (feuilles == null) {
      if (!mounted) {
        return;
      }
      setState(() {
        _enCours = false;
        _erreur = res.erreurOuNull?.message ?? "Impossible de préparer l'export.";
      });
      return;
    }

    try {
      final octets = genererFichierXlsx(feuilles);
      final nom = "gomystock_${_debut.formaterIso()}_${_fin.formaterIso()}.xlsx";
      final chemin = await GardeVerrouillage.executer(
        () => FilePicker.platform.saveFile(
          dialogTitle: "Enregistrer l'export Excel",
          fileName: nom,
          type: FileType.custom,
          allowedExtensions: const ["xlsx"],
          bytes: octets,
        ),
      );
      if (!mounted) {
        return;
      }
      setState(() => _enCours = false);
      if (chemin != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Export Excel enregistré : $nom")),
        );
      }
    } on Object {
      if (!mounted) {
        return;
      }
      setState(() {
        _enCours = false;
        _erreur = "Impossible d'enregistrer le fichier Excel.";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(fournisseurSession);
    if (session == null || !estAutoriseExportExcel(session.role)) {
      return Scaffold(
        appBar: AppBar(title: const Text("Export Excel")),
        body: const EtatVide(
          icone: NomIcone.cadenas,
          titre: "Accès réservé au gérant",
          message: "Seul le gérant peut exporter les données en Excel.",
        ),
      );
    }

    final jetons = context.jetons;
    return Scaffold(
      appBar: AppBar(title: const Text("Export Excel")),
      body: ListView(
        padding: const EdgeInsets.all(ESPACE_16),
        children: [
          Text("Données à inclure", style: JetonsTypographie.titre3.copyWith(color: jetons.texte)),
          const SizedBox(height: ESPACE_8),
          for (final type in TypeDonneeExport.values)
            CheckboxListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(type.libelle),
              value: _types.contains(type),
              onChanged: (coche) {
                setState(() {
                  if (coche == true) {
                    _types.add(type);
                  } else {
                    _types.remove(type);
                  }
                });
              },
            ),
          const Divider(height: ESPACE_24),
          Text("Filtres", style: JetonsTypographie.titre3.copyWith(color: jetons.texte)),
          const SizedBox(height: ESPACE_8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _choisirDate(estDebut: true),
                  icon: const Icon(Icons.calendar_today_outlined, size: 18),
                  label: Text("Du ${_debut.formaterFrancais()}"),
                ),
              ),
              const SizedBox(width: ESPACE_8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _choisirDate(estDebut: false),
                  icon: const Icon(Icons.calendar_today_outlined, size: 18),
                  label: Text("Au ${_fin.formaterFrancais()}"),
                ),
              ),
            ],
          ),
          const SizedBox(height: ESPACE_12),
          DropdownButtonFormField<String>(
            initialValue: _utilisateurId ?? "",
            decoration: const InputDecoration(labelText: "Personne"),
            items: [
              const DropdownMenuItem(value: "", child: Text("Toutes")),
              for (final p in _personnes) DropdownMenuItem(value: p.id, child: Text(p.nom)),
            ],
            onChanged: (id) {
              setState(() {
                if (id == null || id.isEmpty) {
                  _utilisateurId = null;
                  _utilisateurNom = null;
                } else {
                  _utilisateurId = id;
                  _utilisateurNom = _personnes.firstWhere((e) => e.id == id).nom;
                }
              });
            },
          ),
          const SizedBox(height: ESPACE_12),
          TextField(
            controller: _categorie,
            decoration: const InputDecoration(labelText: "Catégorie (facultatif)"),
          ),
          const SizedBox(height: ESPACE_12),
          TextField(
            controller: _client,
            decoration: const InputDecoration(labelText: "Client (facultatif)"),
          ),
          if (_erreur != null) ...[
            const SizedBox(height: ESPACE_12),
            BandeauErreur(message: _erreur!),
          ],
          const SizedBox(height: ESPACE_16),
          BoutonPrincipal(
            libelle: "Enregistrer en Excel (.xlsx)",
            estEnChargement: _enCours,
            auClic: _exporter,
          ),
        ],
      ),
    );
  }
}
