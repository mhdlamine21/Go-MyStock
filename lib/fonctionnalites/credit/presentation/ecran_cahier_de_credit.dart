import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/authentification/presentation/libelles_de_role.dart";
import "package:go_mystock/fonctionnalites/credit/domaine/entites/client_credit.dart";
import "package:go_mystock/fonctionnalites/credit/domaine/services/repartition_paiements_dette.dart";
import "package:go_mystock/fonctionnalites/credit/donnees/lecteur_detail_dette.dart";
import "package:go_mystock/fonctionnalites/facturation/presentation/ecran_de_facture.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/mode_de_paiement.dart";
import "package:go_mystock/fonctionnalites/ventes/presentation/ecran_de_caisse.dart";
import "package:go_mystock/fonctionnalites/ventes/presentation/formatage_d_historique.dart";
import "package:go_mystock/noyau/composants/bandeau_erreur.dart";
import "package:go_mystock/noyau/composants/bouton_principal.dart";
import "package:go_mystock/noyau/composants/etat_vide.dart";
import "package:go_mystock/noyau/composants/icone_go_mystock.dart";
import "package:go_mystock/noyau/composants/nom_icone.dart";
import "package:go_mystock/noyau/composants/pastille_statut.dart";
import "package:go_mystock/noyau/composants/squelette.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/theme/classe_de_largeur.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";
import "package:go_mystock/noyau/types/montant.dart";

// ecran "Cahier de credit" : clients, solde calcule, lien vers les ventes Lebalma,
// facture PDF mise a jour avec les paiements, rappel WhatsApp et echeances au calendrier
class EcranCahierDeCredit extends ConsumerStatefulWidget {
  const EcranCahierDeCredit({super.key});

  @override
  ConsumerState<EcranCahierDeCredit> createState() => _EtatEcranCahierDeCredit();
}

class _EtatEcranCahierDeCredit extends ConsumerState<EcranCahierDeCredit> {
  bool _estEnChargement = true;
  String? _messageErreur;
  List<ResumeClient> _clients = const [];
  Map<String, DetailVenteDette> _detailsParDette = const {};
  String _nomBoutique = "Go MyStock";

  @override
  void initState() {
    super.initState();
    Future.microtask(_charger);
  }

  Future<void> _charger() async {
    final session = ref.read(fournisseurSession);
    if (session == null) {
      return;
    }
    setState(() {
      _estEnChargement = true;
      _messageErreur = null;
    });
    try {
      final resumes = await ref
          .read(fournisseurGererLeCredit)
          .listerResumesClients(session.boutiqueId);
      final lecteur = ref.read(fournisseurLecteurDetailDette);
      final details = <String, DetailVenteDette>{};
      for (final client in resumes) {
        for (final dette in client.dettes) {
          final detail = await lecteur.chargerPourDette(dette);
          if (detail != null) {
            details[dette.dette.id] = detail;
          }
        }
      }
      final base = ref.read(fournisseurBaseLocale);
      final boutique = await (base.select(base.boutiques)
            ..where((table) => table.id.equals(session.boutiqueId)))
          .getSingleOrNull();
      if (!mounted) {
        return;
      }
      setState(() {
        _clients = resumes;
        _detailsParDette = details;
        _nomBoutique = boutique?.nom ?? "Go MyStock";
        _estEnChargement = false;
      });
    } on Object {
      if (!mounted) {
        return;
      }
      setState(() {
        _estEnChargement = false;
        _messageErreur = "Impossible de charger le cahier de crédit.";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(fournisseurSession);
    final jetons = context.jetons;
    final marge = ClasseDeLargeur.depuisLargeur(MediaQuery.sizeOf(context).width).margeEcran;

    return Scaffold(
      appBar: AppBar(title: const Text("Cahier de crédit")),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _ouvrirCreationClient(session?.boutiqueId),
        icon: IconeGoMyStock(NomIcone.ajouter, couleur: jetons.surPrimaire),
        label: const Text("Nouveau client"),
      ),
      body: Padding(
        padding: EdgeInsets.all(marge),
        child: _contenu(session?.utilisateurId, session?.boutiqueId, session?.role),
      ),
    );
  }

  Widget _contenu(String? utilisateurId, String? boutiqueId, Role? role) {
    if (_estEnChargement) {
      return ListView(
        children: const [
          Squelette(hauteur: 80),
          SizedBox(height: ESPACE_8),
          Squelette(hauteur: 80),
        ],
      );
    }
    final erreur = _messageErreur;
    if (erreur != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BandeauErreur(message: erreur),
          const SizedBox(height: ESPACE_12),
          BoutonPrincipal(libelle: "Réessayer", auClic: _charger),
        ],
      );
    }
    if (_clients.isEmpty) {
      return const EtatVide(
        icone: NomIcone.utilisateurs,
        titre: "Aucun client à crédit",
        message: "Ajoutez un client avec son téléphone pour suivre ses dettes.",
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 88),
      itemCount: _clients.length,
      separatorBuilder: (_, _) => const SizedBox(height: ESPACE_8),
      itemBuilder: (_, index) {
        final resume = _clients[index];
        return _CarteClient(
          resume: resume,
          surClic: () {
            if (utilisateurId == null || boutiqueId == null || role == null) {
              return;
            }
            _ouvrirDetailClient(
              resume: resume,
              utilisateurId: utilisateurId,
              boutiqueId: boutiqueId,
              role: role,
            );
          },
        );
      },
    );
  }

  Future<void> _ouvrirCreationClient(String? boutiqueId) async {
    if (boutiqueId == null) {
      return;
    }
    final nom = TextEditingController();
    final telephone = TextEditingController();
    final plafond = TextEditingController(text: "0");
    String? erreur;

    final cree = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (contexte) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: ESPACE_16,
                right: ESPACE_16,
                bottom: MediaQuery.viewInsetsOf(ctx).bottom + ESPACE_16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text("Nouveau client", style: JetonsTypographie.titre2),
                  const SizedBox(height: ESPACE_12),
                  TextField(
                    controller: nom,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: "Nom complet"),
                  ),
                  const SizedBox(height: ESPACE_12),
                  TextField(
                    controller: telephone,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: "Téléphone"),
                  ),
                  const SizedBox(height: ESPACE_12),
                  TextField(
                    controller: plafond,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: "Plafond de crédit (FCFA)",
                      helperText: "0 = accord du gérant requis pour tout crédit.",
                    ),
                  ),
                  if (erreur != null) ...[
                    const SizedBox(height: ESPACE_12),
                    BandeauErreur(message: erreur!),
                  ],
                  const SizedBox(height: ESPACE_16),
                  BoutonPrincipal(
                    libelle: "Enregistrer",
                    auClic: () async {
                      final valeurPlafond = int.tryParse(plafond.text.trim()) ?? -1;
                      final resultat = await ref.read(fournisseurGererLeCredit).creerClient(
                        boutiqueId: boutiqueId,
                        nom: nom.text,
                        telephone: telephone.text,
                        plafondCredit: Montant(valeurPlafond),
                      );
                      if (resultat.estSucces) {
                        if (ctx.mounted) {
                          Navigator.of(ctx).pop(true);
                        }
                        return;
                      }
                      setModalState(() {
                        erreur = resultat.erreurOuNull!.message;
                      });
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    nom.dispose();
    telephone.dispose();
    plafond.dispose();
    if (cree == true) {
      await _charger();
    }
  }

  Future<void> _vendreEnLebalma(ClientCredit client) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EcranDeCaisse(
          modeLebalmaInitial: true,
          clientInitialId: client.id,
          afficherBarreApp: true,
        ),
      ),
    );
    await _charger();
  }

  Future<void> _rappelerSurWhatsApp(ResumeClient resume) async {
    DateTime? prochaineEcheance;
    for (final d in resume.dettes) {
      final ech = d.dette.echeance;
      if (ech == null || d.estSoldee || d.dette.statut == StatutDeDette.annulee) {
        continue;
      }
      if (prochaineEcheance == null || ech.isBefore(prochaineEcheance)) {
        prochaineEcheance = ech;
      }
    }
    final message = RepartitionPaiementsDette.messageRappelWhatsApp(
      nomClient: resume.client.nom,
      nomBoutique: _nomBoutique,
      resteAPayer: resume.soldeTotal,
      echeance: prochaineEcheance,
    );
    final lien = RepartitionPaiementsDette.lienWhatsApp(resume.client.telephone);

    await showDialog<void>(
      context: context,
      builder: (dialogue) => AlertDialog(
        title: const Text("Rappeler sur WhatsApp"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Numéro : ${resume.client.telephone}",
              style: JetonsTypographie.corpsPetit,
            ),
            const SizedBox(height: ESPACE_4),
            SelectableText(
              lien,
              style: JetonsTypographie.corpsPetit,
            ),
            const SizedBox(height: ESPACE_12),
            SelectableText(message),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogue).pop(),
            child: const Text("Fermer"),
          ),
          FilledButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: message));
              if (!dialogue.mounted) {
                return;
              }
              Navigator.of(dialogue).pop();
              if (!mounted) {
                return;
              }
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text("Message copié. Collez-le dans WhatsApp pour prévenir le client."),
                ),
              );
            },
            icon: const Icon(Icons.copy_outlined, size: 18),
            label: const Text("Copier le message"),
          ),
        ],
      ),
    );
  }

  Future<void> _ouvrirFactureDette(ResumeDette resume, DetailVenteDette detail) async {
    final facture = detail.construireFacture(
      nomClient: resume.client.nom,
      roleCaissier: LibellesDeRole.pour(detail.roleVendeur),
      formaterUnite: FormatageDHistorique.quantite,
    );
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => EcranDeFacture(facture: facture)),
    );
  }

  Future<void> _ouvrirDetailClient({
    required ResumeClient resume,
    required String utilisateurId,
    required String boutiqueId,
    required Role role,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: ESPACE_16,
            right: ESPACE_16,
            bottom: MediaQuery.viewInsetsOf(ctx).bottom + ESPACE_16,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(resume.client.nom, style: JetonsTypographie.titre2),
                Text(resume.client.telephone, style: JetonsTypographie.corpsPetit),
                const SizedBox(height: ESPACE_8),
                Text(
                  "Solde dû : ${resume.soldeTotal.formater()}",
                  style: JetonsTypographie.titre3,
                ),
                const SizedBox(height: ESPACE_12),
                BoutonPrincipal(
                  libelle: "Vendre en Lebalma",
                  auClic: () async {
                    Navigator.of(ctx).pop();
                    await _vendreEnLebalma(resume.client);
                  },
                ),
                const SizedBox(height: ESPACE_8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          Navigator.of(ctx).pop();
                          await _ouvrirNouvelleDette(
                            client: resume.client,
                            boutiqueId: boutiqueId,
                            role: role,
                          );
                        },
                        child: const Text("Ajouter une dette"),
                      ),
                    ),
                    if (resume.soldeTotal.francs > 0) ...[
                      const SizedBox(width: ESPACE_8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            Navigator.of(ctx).pop();
                            await _rappelerSurWhatsApp(resume);
                          },
                          icon: const Icon(Icons.chat_outlined, size: 18),
                          label: const Text("Rappeler"),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: ESPACE_16),
                for (final resumeDette in resume.dettes)
                  _LigneDetteCard(
                    resume: resumeDette,
                    detailVente: _detailsParDette[resumeDette.dette.id],
                    maintenant: resume.maintenant,
                    surFacture: () async {
                      final detail = _detailsParDette[resumeDette.dette.id];
                      if (detail == null) {
                        return;
                      }
                      Navigator.of(ctx).pop();
                      await _ouvrirFactureDette(resumeDette, detail);
                    },
                    surPayer: () async {
                      Navigator.of(ctx).pop();
                      await _ouvrirPaiement(
                        resume: resumeDette,
                        utilisateurId: utilisateurId,
                      );
                    },
                    surAnnuler: () async {
                      Navigator.of(ctx).pop();
                      await _ouvrirAnnulation(
                        detteId: resumeDette.dette.id,
                        utilisateurId: utilisateurId,
                      );
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _ouvrirNouvelleDette({
    required ClientCredit client,
    required String boutiqueId,
    required Role role,
  }) async {
    final montant = TextEditingController();
    DateTime? echeance;
    String? erreur;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (contexte, setModalState) {
            String libelleEcheance = "Date d'échéance (facultative)";
            final choisie = echeance;
            if (choisie != null) {
              libelleEcheance = "Échéance : ${DateCalendaire.depuis(choisie).formaterFrancais()}";
            }
            return Padding(
              padding: EdgeInsets.only(
                left: ESPACE_16,
                right: ESPACE_16,
                bottom: MediaQuery.viewInsetsOf(contexte).bottom + ESPACE_16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text("Ajouter une dette · ${client.nom}", style: JetonsTypographie.titre2),
                  const SizedBox(height: ESPACE_12),
                  TextField(
                    controller: montant,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: "Montant (FCFA)"),
                  ),
                  const SizedBox(height: ESPACE_12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final maintenant = DateTime.now();
                      final debut = DateTime(maintenant.year, maintenant.month, maintenant.day);
                      final date = await showDatePicker(
                        context: contexte,
                        initialDate: echeance ?? debut.add(const Duration(days: 7)),
                        firstDate: debut,
                        lastDate: debut.add(const Duration(days: 365 * 2)),
                        helpText: "Date d'échéance",
                        cancelText: "Annuler",
                        confirmText: "Choisir",
                      );
                      if (date != null) {
                        setModalState(() {
                          echeance = DateTime(date.year, date.month, date.day, 23, 59);
                        });
                      }
                    },
                    icon: const Icon(Icons.calendar_today_outlined, size: 18),
                    label: Text(libelleEcheance),
                  ),
                  if (erreur != null) ...[
                    const SizedBox(height: ESPACE_12),
                    BandeauErreur(message: erreur!),
                  ],
                  const SizedBox(height: ESPACE_16),
                  BoutonPrincipal(
                    libelle: "Enregistrer la dette",
                    auClic: () async {
                      final valeur = int.tryParse(montant.text.trim()) ?? 0;
                      final resultat = await ref.read(fournisseurGererLeCredit).enregistrerDette(
                        boutiqueId: boutiqueId,
                        clientId: client.id,
                        montant: Montant(valeur),
                        roleDemandeur: role,
                        echeance: echeance,
                      );
                      if (resultat.estSucces) {
                        if (contexte.mounted) {
                          Navigator.of(contexte).pop(true);
                        }
                        return;
                      }
                      setModalState(() {
                        erreur = resultat.erreurOuNull!.message;
                      });
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    montant.dispose();
    if (ok == true) {
      await _charger();
    }
  }

  Future<void> _ouvrirPaiement({
    required ResumeDette resume,
    required String utilisateurId,
  }) async {
    final montant = TextEditingController(text: "${resume.soldeRestant.francs}");
    String? erreur;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (contexte, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: ESPACE_16,
                right: ESPACE_16,
                bottom: MediaQuery.viewInsetsOf(contexte).bottom + ESPACE_16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text("Paiement · ${resume.client.nom}", style: JetonsTypographie.titre2),
                  Text(
                    "Reste à payer : ${resume.soldeRestant.formater()}",
                    style: JetonsTypographie.corpsPetit,
                  ),
                  const SizedBox(height: ESPACE_12),
                  TextField(
                    controller: montant,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: "Montant payé (FCFA)"),
                  ),
                  if (erreur != null) ...[
                    const SizedBox(height: ESPACE_12),
                    BandeauErreur(message: erreur!),
                  ],
                  const SizedBox(height: ESPACE_16),
                  BoutonPrincipal(
                    libelle: "Valider le paiement",
                    auClic: () async {
                      final valeur = int.tryParse(montant.text.trim()) ?? 0;
                      final resultat = await ref.read(fournisseurGererLeCredit).enregistrerPaiement(
                        detteId: resume.dette.id,
                        montant: Montant(valeur),
                        modeDePaiement: ModeDePaiement.especes,
                        utilisateurId: utilisateurId,
                      );
                      if (resultat.estSucces) {
                        if (contexte.mounted) {
                          Navigator.of(contexte).pop(true);
                        }
                        return;
                      }
                      setModalState(() {
                        erreur = resultat.erreurOuNull!.message;
                      });
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    montant.dispose();
    if (ok == true) {
      await _charger();
    }
  }

  Future<void> _ouvrirAnnulation({
    required String detteId,
    required String utilisateurId,
  }) async {
    final motif = TextEditingController();
    String? erreur;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (contexte, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: ESPACE_16,
                right: ESPACE_16,
                bottom: MediaQuery.viewInsetsOf(contexte).bottom + ESPACE_16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text("Annuler la dette", style: JetonsTypographie.titre2),
                  const SizedBox(height: ESPACE_12),
                  TextField(
                    controller: motif,
                    decoration: const InputDecoration(labelText: "Motif d'annulation (obligatoire)"),
                  ),
                  if (erreur != null) ...[
                    const SizedBox(height: ESPACE_12),
                    BandeauErreur(message: erreur!),
                  ],
                  const SizedBox(height: ESPACE_16),
                  BoutonPrincipal(
                    libelle: "Confirmer l'annulation",
                    auClic: () async {
                      final resultat = await ref.read(fournisseurGererLeCredit).annulerDette(
                        detteId: detteId,
                        motif: motif.text,
                        annuleePar: utilisateurId,
                      );
                      if (resultat.estSucces) {
                        if (contexte.mounted) {
                          Navigator.of(contexte).pop(true);
                        }
                        return;
                      }
                      setModalState(() {
                        erreur = resultat.erreurOuNull!.message;
                      });
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    motif.dispose();
    if (ok == true) {
      await _charger();
    }
  }
}

class _CarteClient extends StatelessWidget {
  const _CarteClient({required this.resume, required this.surClic});

  final ResumeClient resume;
  final VoidCallback surClic;

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    return Material(
      color: jetons.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(RAYON_CARTE),
        side: BorderSide(color: jetons.bordure),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(RAYON_CARTE),
        onTap: surClic,
        child: Padding(
          padding: const EdgeInsets.all(ESPACE_12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      resume.client.nom,
                      style: JetonsTypographie.titre3.copyWith(color: jetons.texte),
                    ),
                    Text(
                      resume.client.telephone,
                      style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    resume.soldeTotal.formater(),
                    style: JetonsTypographie.titre3.copyWith(color: jetons.texte),
                  ),
                  if (resume.aUneEcheanceDepassee)
                    const PastilleStatut(
                      texte: "Échéance dépassée",
                      type: TypeDePastille.erreur,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LigneDetteCard extends StatelessWidget {
  const _LigneDetteCard({
    required this.resume,
    required this.detailVente,
    required this.maintenant,
    required this.surFacture,
    required this.surPayer,
    required this.surAnnuler,
  });

  final ResumeDette resume;
  final DetailVenteDette? detailVente;
  final DateTime maintenant;
  final VoidCallback surFacture;
  final VoidCallback surPayer;
  final VoidCallback surAnnuler;

  String _dateEtHeure(DateTime instant) {
    final local = instant.toLocal();
    final date = DateCalendaire.depuis(local).formaterFrancais();
    final h = local.hour.toString().padLeft(2, "0");
    final m = local.minute.toString().padLeft(2, "0");
    return "$date à $h h $m";
  }

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    final annulee = resume.dette.statut == StatutDeDette.annulee;
    final soldee = resume.estSoldee;
    final detail = detailVente;
    final echeance = resume.dette.echeance;

    return Container(
      margin: const EdgeInsets.only(bottom: ESPACE_8),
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
                  "Dette : ${resume.dette.montantInitial.formater()}",
                  style: JetonsTypographie.titre3.copyWith(color: jetons.texte),
                ),
              ),
              if (annulee)
                const PastilleStatut(texte: "Annulée", type: TypeDePastille.neutre)
              else if (soldee)
                const PastilleStatut(texte: "Soldée", type: TypeDePastille.succes)
              else if (resume.estEnRetard(maintenant))
                const PastilleStatut(texte: "En retard", type: TypeDePastille.erreur),
            ],
          ),
          Text(
            "Reste : ${resume.soldeRestant.formater()} · Payé : ${resume.montantPaye.formater()}",
            style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
          ),
          if (echeance != null && !soldee && !annulee)
            Text(
              "Échéance : ${DateCalendaire.depuis(echeance).formaterFrancais()}",
              style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
            ),
          if (detail != null) ...[
            const SizedBox(height: ESPACE_8),
            Text(
              "Vente du ${_dateEtHeure(detail.vente.creeLe)} · Vendeur : ${detail.nomVendeur}",
              style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texte),
            ),
            const SizedBox(height: ESPACE_4),
            for (final etatLigne in detail.repartition.lignes)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  "${etatLigne.ligne.libelle} (${FormatageDHistorique.quantite(etatLigne.ligne.quantite, etatLigne.ligne.diviseurDePrix)}) : "
                  "${etatLigne.montantPayeTotal.formater()} / ${etatLigne.ligne.totalLigne.formater()} (${etatLigne.statut})",
                  style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
                ),
              ),
          ],
          if (annulee && resume.dette.motifAnnulation != null)
            Text(
              "Motif : ${resume.dette.motifAnnulation}",
              style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
            ),
          const SizedBox(height: ESPACE_8),
          Wrap(
            spacing: ESPACE_8,
            children: [
              if (detail != null)
                TextButton.icon(
                  onPressed: surFacture,
                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                  label: const Text("Facture PDF"),
                ),
              if (!annulee && !soldee) ...[
                TextButton(onPressed: surPayer, child: const Text("Payer")),
                TextButton(onPressed: surAnnuler, child: const Text("Annuler")),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
