import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/inventaire/domaine/entites/inventaire_programme.dart";
import "package:go_mystock/fonctionnalites/inventaire/donnees/depot_d_inventaires_local.dart";
import "package:go_mystock/fonctionnalites/inventaire/presentation/ecran_de_comptage.dart";
import "package:go_mystock/noyau/composants/etat_vide.dart";
import "package:go_mystock/noyau/composants/nom_icone.dart";
import "package:go_mystock/noyau/composants/pastille_statut.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/securite/politique_de_permissions.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/theme/classe_de_largeur.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";

class EcranGestionInventaires extends ConsumerStatefulWidget {
  const EcranGestionInventaires({super.key});

  @override
  ConsumerState<EcranGestionInventaires> createState() => _EtatEcranGestionInventaires();
}

class _EtatEcranGestionInventaires extends ConsumerState<EcranGestionInventaires> {
  List<PlanningDInventaire> _plannings = const [];
  List<ResumeSessionDInventaire> _sessions = const [];
  bool _chargement = true;

  @override
  void initState() {
    super.initState();
    Future.microtask(_charger);
  }

  DepotDInventairesLocal get _depot {
    return DepotDInventairesLocal(
      ref.read(fournisseurBaseLocale),
      ref.read(fournisseurHorloge),
      ref.read(fournisseurGenerateurDIdentifiants),
    );
  }

  Future<void> _charger() async {
    final session = ref.read(fournisseurSession);
    if (session == null) {
      return;
    }
    final plannings = await _depot.listerPlannings(
      boutiqueId: session.boutiqueId,
      role: session.role,
      utilisateurId: session.utilisateurId,
    );
    final sessions = await _depot.listerSessions(
      session.boutiqueId,
      role: session.role,
      utilisateurId: session.utilisateurId,
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _plannings = plannings;
      _sessions = sessions;
      _chargement = false;
    });
  }

  Future<void> _programmer() async {
    final session = ref.read(fournisseurSession);
    if (session == null || session.role != Role.gerant) {
      return;
    }
    final equipe = await ref.read(fournisseurDepotDUtilisateurs).listerActifs(session.boutiqueId);
    if (!mounted) {
      return;
    }
    final titre = TextEditingController(text: "Vérification du stock");
    var frequence = FrequenceDInventaire.semaine;
    String? assigneA;
    var date = DateTime.now();

    final valide = await showDialog<bool>(
      context: context,
      builder: (dialogue) => StatefulBuilder(
        builder: (contexte, maj) => AlertDialog(
          title: const Text("Programmer une vérification"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: titre,
                  decoration: const InputDecoration(labelText: "Titre"),
                ),
                const SizedBox(height: ESPACE_12),
                DropdownButtonFormField<FrequenceDInventaire>(
                  initialValue: frequence,
                  decoration: const InputDecoration(labelText: "Fréquence"),
                  items: [
                    for (final option in FrequenceDInventaire.values)
                      DropdownMenuItem(value: option, child: Text(option.libelle)),
                  ],
                  onChanged: (valeur) {
                    if (valeur != null) {
                      maj(() => frequence = valeur);
                    }
                  },
                ),
                const SizedBox(height: ESPACE_12),
                DropdownButtonFormField<String?>(
                  initialValue: assigneA,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: "Confier à"),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text("Toute l'équipe"),
                    ),
                    for (final membre in equipe)
                      DropdownMenuItem<String?>(
                        value: membre.id,
                        child: Text(membre.nom),
                      ),
                  ],
                  onChanged: (valeur) => maj(() => assigneA = valeur),
                ),
                const SizedBox(height: ESPACE_12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final choisie = await showDatePicker(
                      context: contexte,
                      initialDate: date,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 730)),
                      cancelText: "Annuler",
                      confirmText: "Choisir",
                    );
                    if (choisie != null) {
                      maj(() => date = choisie);
                    }
                  },
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: Text("Début : ${_formaterDate(date)}"),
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
              onPressed: () => Navigator.of(dialogue).pop(true),
              child: const Text("Enregistrer"),
            ),
          ],
        ),
      ),
    );
    final texteTitre = titre.text;
    titre.dispose();
    if (valide != true || !mounted) {
      return;
    }
    final res = await _depot.programmer(
      boutiqueId: session.boutiqueId,
      role: session.role,
      titre: texteTitre,
      frequence: frequence,
      prochaineEcheance: date,
      assigneA: assigneA,
      creePar: session.utilisateurId,
    );
    if (!mounted) {
      return;
    }
    if (res.erreurOuNull != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.erreurOuNull!.message)),
      );
      return;
    }
    await _charger();
  }

  Future<void> _lancerComptage({String? planningId, String titre = "Vérification du stock"}) async {
    final envoye = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => EcranDeComptage(planningId: planningId, titre: titre),
      ),
    );
    if (envoye == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Vérification envoyée. En attente de validation du gérant."),
        ),
      );
      await _charger();
    }
  }

  Future<void> _valider(ResumeSessionDInventaire resume) async {
    final session = ref.read(fournisseurSession);
    if (session == null || session.role != Role.gerant) {
      return;
    }
    final res = await _depot.validerEtCorriger(
      sessionId: resume.id,
      boutiqueId: session.boutiqueId,
      emplacementId: session.emplacementId,
      gerantId: session.utilisateurId,
      role: session.role,
      enregistrerInventaire: ref.read(fournisseurEnregistrerInventaire),
    );
    if (!mounted) {
      return;
    }
    if (res.erreurOuNull != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Impossible de valider la correction du stock.")),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Stock corrigé et inventaire validé.")),
    );
    await _charger();
  }

  String _formaterDate(DateTime date) {
    final local = date.toLocal();
    final j = local.day.toString().padLeft(2, "0");
    final m = local.month.toString().padLeft(2, "0");
    return "$j/$m/${local.year}";
  }

  String _formaterDateHeure(DateTime date) {
    final local = date.toLocal();
    final h = local.hour.toString().padLeft(2, "0");
    final min = local.minute.toString().padLeft(2, "0");
    return "${_formaterDate(local)} à $h h $min";
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(fournisseurSession);
    if (session == null) {
      return const Scaffold(
        body: EtatVide(
          icone: NomIcone.cadenas,
          titre: "Connexion requise",
          message: "Connectez-vous pour voir les inventaires.",
        ),
      );
    }
    final estGerant = session.role == Role.gerant;
    final peutLancer = PolitiqueDePermissions.autorise(session.role, Permission.lancerInventaire);
    final jetons = context.jetons;
    final marge = ClasseDeLargeur.depuisLargeur(MediaQuery.sizeOf(context).width).margeEcran;
    return Scaffold(
      appBar: AppBar(title: const Text("Gestion des inventaires")),
      body: SafeArea(child: _corps(estGerant, peutLancer, jetons, marge)),
    );
  }

  Widget _corps(bool estGerant, bool peutLancer, JetonsCouleurs jetons, double marge) {
    if (_chargement) {
      return const Center(child: CircularProgressIndicator());
    }
    return ListView(
      padding: EdgeInsets.all(marge),
      children: [
                  Wrap(
                    spacing: ESPACE_8,
                    runSpacing: ESPACE_8,
                    children: [
                      if (peutLancer)
                        FilledButton.icon(
                          onPressed: () => _lancerComptage(),
                          icon: const Icon(Icons.fact_check_outlined),
                          label: const Text("Vérifier maintenant"),
                        ),
                      if (estGerant)
                        OutlinedButton.icon(
                          onPressed: _programmer,
                          icon: const Icon(Icons.schedule_outlined),
                          label: const Text("Programmer"),
                        ),
                    ],
                  ),
                  const SizedBox(height: ESPACE_24),
                  Text(
                    "Vérifications programmées",
                    style: JetonsTypographie.titre2.copyWith(color: jetons.texte),
                  ),
                  const SizedBox(height: ESPACE_8),
                  if (_plannings.isEmpty)
                    Text(
                      "Aucune vérification programmée.",
                      style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
                    ),
                  for (final planning in _plannings) ...[
                    Container(
                      padding: const EdgeInsets.all(ESPACE_12),
                      decoration: BoxDecoration(
                        color: jetons.surface,
                        borderRadius: BorderRadius.circular(RAYON_CARTE),
                        border: Border.all(color: jetons.bordure),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  planning.titre,
                                  style: JetonsTypographie.titre3.copyWith(color: jetons.texte),
                                ),
                                Text(
                                  "${planning.frequence.libelle} · Prochaine : "
                                  "${_formaterDate(planning.prochaineEcheance)}",
                                  style: JetonsTypographie.corpsPetit
                                      .copyWith(color: jetons.texteDoux),
                                ),
                                Text(
                                  "Confié à : ${planning.assigneANom ?? "Toute l'équipe"}",
                                  style: JetonsTypographie.corpsPetit
                                      .copyWith(color: jetons.texteDoux),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: () => _lancerComptage(
                              planningId: planning.id,
                              titre: planning.titre,
                            ),
                            child: const Text("Vérifier"),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: ESPACE_8),
                  ],
                  const SizedBox(height: ESPACE_24),
                  Text(
                    "Historique des vérifications",
                    style: JetonsTypographie.titre2.copyWith(color: jetons.texte),
                  ),
                  const SizedBox(height: ESPACE_8),
                  if (_sessions.isEmpty)
                    const EtatVide(
                      icone: NomIcone.inventaire,
                      titre: "Aucun inventaire",
                      message: "Les vérifications effectuées apparaîtront ici.",
                    ),
                  for (final resume in _sessions) ...[
                    _carteSession(resume, estGerant, jetons),
                    const SizedBox(height: ESPACE_8),
                  ],
                ],
              );
  }

  Widget _carteSession(
    ResumeSessionDInventaire resume,
    bool estGerant,
    JetonsCouleurs jetons,
  ) {
    var typePastille = TypeDePastille.succes;
    if (resume.statut == StatutDInventaire.enAttenteValidation) {
      typePastille = TypeDePastille.avertissement;
    }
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
          Row(
            children: [
              Expanded(
                child: Text(
                  _formaterDateHeure(resume.creeLe),
                  style: JetonsTypographie.titre3.copyWith(color: jetons.texte),
                ),
              ),
              PastilleStatut(texte: resume.statut.libelle, type: typePastille),
            ],
          ),
          const SizedBox(height: ESPACE_4),
          Text(
            "Personne : ${resume.personne}",
            style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
          ),
          Text(
            "Produits vérifiés : ${resume.produitsVerifies} · "
            "Manquants : ${resume.manquants} · En trop : ${resume.enTrop}",
            style: JetonsTypographie.corps.copyWith(color: jetons.texte),
          ),
          if (estGerant && resume.statut == StatutDInventaire.enAttenteValidation) ...[
            const SizedBox(height: ESPACE_8),
            FilledButton.icon(
              onPressed: () => _valider(resume),
              icon: const Icon(Icons.check_circle_outline),
              label: const Text("Valider et corriger"),
            ),
          ],
        ],
      ),
    );
  }
}
