import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/credit/domaine/entites/client_credit.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/mode_de_paiement.dart";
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
import "package:go_mystock/noyau/types/montant.dart";

// ecran "Cahier de credit" : clients, solde calcule, paiement partiel, annulation et echeances
class EcranCahierDeCredit extends ConsumerStatefulWidget {
  const EcranCahierDeCredit({super.key});

  @override
  ConsumerState<EcranCahierDeCredit> createState() => _EtatEcranCahierDeCredit();
}

class _EtatEcranCahierDeCredit extends ConsumerState<EcranCahierDeCredit> {
  bool _estEnChargement = true;
  String? _messageErreur;
  List<ResumeClient> _clients = const [];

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
      if (!mounted) {
        return;
      }
      setState(() {
        _clients = resumes;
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
                      helperText: "0 = illimité pour le gérant, accord requis pour vendeur.",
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
                  libelle: "Nouvelle dette",
                  auClic: () async {
                    Navigator.of(ctx).pop();
                    await _ouvrirNouvelleDette(
                      client: resume.client,
                      boutiqueId: boutiqueId,
                      role: role,
                    );
                  },
                ),
                const SizedBox(height: ESPACE_16),
                for (final resumeDette in resume.dettes)
                  _LigneDetteCard(
                    resume: resumeDette,
                    maintenant: resume.maintenant,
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
    final joursEcheance = TextEditingController(text: "7");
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
                  Text("Ajouter une dette · ${client.nom}", style: JetonsTypographie.titre2),
                  const SizedBox(height: ESPACE_12),
                  TextField(
                    controller: montant,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: "Montant (FCFA)"),
                  ),
                  const SizedBox(height: ESPACE_12),
                  TextField(
                    controller: joursEcheance,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: "Échéance (dans combien de jours)"),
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
                      final jours = int.tryParse(joursEcheance.text.trim());
                      DateTime? echeance;
                      if (jours != null && jours > 0) {
                        echeance = ref.read(fournisseurHorloge).maintenant().add(
                          Duration(days: jours),
                        );
                      }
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
    joursEcheance.dispose();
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
    required this.maintenant,
    required this.surPayer,
    required this.surAnnuler,
  });

  final ResumeDette resume;
  final DateTime maintenant;
  final VoidCallback surPayer;
  final VoidCallback surAnnuler;

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    final annulee = resume.dette.statut == StatutDeDette.annulee;
    final soldee = resume.estSoldee;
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
          if (annulee && resume.dette.motifAnnulation != null)
            Text(
              "Motif : ${resume.dette.motifAnnulation}",
              style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
            ),
          if (!annulee && !soldee) ...[
            const SizedBox(height: ESPACE_8),
            Row(
              children: [
                TextButton(onPressed: surPayer, child: const Text("Payer")),
                TextButton(onPressed: surAnnuler, child: const Text("Annuler")),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
