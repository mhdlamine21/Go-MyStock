import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/credit/domaine/cas_d_usage/gerer_le_credit.dart";
import "package:go_mystock/fonctionnalites/credit/domaine/entites/client_credit.dart";
import "package:go_mystock/fonctionnalites/credit/domaine/services/calculateur_encaissement_credit.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/ligne_de_panier.dart";
import "package:go_mystock/noyau/composants/bandeau_erreur.dart";
import "package:go_mystock/noyau/composants/bouton_principal.dart";
import "package:go_mystock/noyau/composants/pastille_statut.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";
import "package:go_mystock/noyau/types/montant.dart";

final class SaisieEncaissement {
  const SaisieEncaissement({
    required this.calcul,
    this.clientIdExistant,
    this.clientNom,
    this.clientTelephone,
    this.idsPrioritaires = const [],
    this.echeance,
  });

  final CalculEncaissement calcul;
  final String? clientIdExistant;
  final String? clientNom;
  final String? clientTelephone;
  final List<String> idsPrioritaires;
  final DateTime? echeance;
}

// feuille d'encaissement Normal ou Lebalma :
// - Normal : montant recu >= total, monnaie a rendre, aucune dette possible
// - Lebalma : choix client (recherche ou nouveau sans doublon telephone),
//   articles payes coches -> montant recu mis a jour, echeance au calendrier
class FeuilleEncaissementCredit extends ConsumerStatefulWidget {
  const FeuilleEncaissementCredit({
    super.key,
    required this.total,
    required this.lignes,
    this.modeLebalma = false,
    this.clients = const [],
    this.clientInitialId,
    this.plafondParDefaut = const Montant(0),
    this.surOuvrirCahier,
  });

  final Montant total;
  final List<LigneDePanier> lignes;
  final bool modeLebalma;
  final List<ResumeClient> clients;
  final String? clientInitialId;
  final Montant plafondParDefaut;
  final VoidCallback? surOuvrirCahier;

  @override
  ConsumerState<FeuilleEncaissementCredit> createState() => _EtatFeuilleEncaissementCredit();
}

class _EtatFeuilleEncaissementCredit extends ConsumerState<FeuilleEncaissementCredit> {
  late final TextEditingController _montantRecu;
  final TextEditingController _rechercheClient = TextEditingController();
  final TextEditingController _clientNom = TextEditingController();
  final TextEditingController _clientTelephone = TextEditingController();
  final List<String> _idsPrioritaires = [];
  String? _clientIdSelectionne;
  bool _estNouveauClient = false;
  DateTime? _echeance;
  String? _infoDoublon;
  String? _erreur;

  @override
  void initState() {
    super.initState();
    if (widget.modeLebalma) {
      _montantRecu = TextEditingController(text: "0");
    } else {
      _montantRecu = TextEditingController(text: "${widget.total.francs}");
    }
    final initial = widget.clientInitialId;
    if (initial != null && widget.clients.any((r) => r.client.id == initial)) {
      _clientIdSelectionne = initial;
    }
  }

  @override
  void dispose() {
    _montantRecu.dispose();
    _rechercheClient.dispose();
    _clientNom.dispose();
    _clientTelephone.dispose();
    super.dispose();
  }

  ResumeClient? get _clientSelectionne {
    final id = _clientIdSelectionne;
    if (id == null) {
      return null;
    }
    for (final resume in widget.clients) {
      if (resume.client.id == id) {
        return resume;
      }
    }
    return null;
  }

  CalculEncaissement _calculer() {
    final recu = int.tryParse(_montantRecu.text.trim()) ?? 0;
    final lignes = widget.lignes
        .map(
          (ligne) => LigneAEncaisser(
            declinaisonId: ligne.declinaisonId,
            libelle: ligne.libelle,
            montantLigne: ligne.total,
          ),
        )
        .toList();
    return CalculateurEncaissementCredit.calculer(
      total: widget.total,
      montantRecu: Montant(recu),
      lignes: lignes,
      idsPrioritaires: _idsPrioritaires,
    );
  }

  // cocher les articles payes met a jour "Montant recu" avec leur somme (modifiable ensuite)
  void _basculerPriorite(String declinaisonId, bool estCoche) {
    setState(() {
      if (estCoche) {
        if (!_idsPrioritaires.contains(declinaisonId)) {
          _idsPrioritaires.add(declinaisonId);
        }
      } else {
        _idsPrioritaires.remove(declinaisonId);
      }
      var sommeCoches = 0;
      for (final ligne in widget.lignes) {
        if (_idsPrioritaires.contains(ligne.declinaisonId)) {
          sommeCoches += ligne.total.francs;
        }
      }
      _montantRecu.text = "$sommeCoches";
      _erreur = null;
    });
  }

  List<ResumeClient> _clientsFiltres() {
    final brut = _rechercheClient.text.trim();
    if (brut.isEmpty) {
      return widget.clients.take(6).toList();
    }
    final minuscule = brut.toLowerCase();
    final chiffres = GererLeCredit.normaliserTelephone(brut);
    return [
      for (final resume in widget.clients)
        if (resume.client.nom.toLowerCase().contains(minuscule) ||
            (chiffres.isNotEmpty &&
                GererLeCredit.normaliserTelephone(resume.client.telephone).contains(chiffres)))
          resume,
    ];
  }

  ResumeClient? _trouverDoublonTelephone(String telephone) {
    final normalise = GererLeCredit.normaliserTelephone(telephone);
    if (normalise.isEmpty) {
      return null;
    }
    for (final resume in widget.clients) {
      if (GererLeCredit.normaliserTelephone(resume.client.telephone) == normalise) {
        return resume;
      }
    }
    return null;
  }

  Future<void> _choisirEcheance() async {
    final maintenant = DateTime.now();
    final debut = DateTime(maintenant.year, maintenant.month, maintenant.day);
    final initiale = _echeance ?? debut.add(const Duration(days: 7));
    var dateInitiale = initiale;
    if (dateInitiale.isBefore(debut)) {
      dateInitiale = debut;
    }
    final choisie = await showDatePicker(
      context: context,
      initialDate: dateInitiale,
      firstDate: debut,
      lastDate: debut.add(const Duration(days: 365 * 2)),
      helpText: "Date d'échéance",
      cancelText: "Annuler",
      confirmText: "Choisir",
    );
    if (choisie != null) {
      setState(() {
        _echeance = DateTime(choisie.year, choisie.month, choisie.day, 23, 59);
      });
    }
  }

  void _valider(CalculEncaissement calcul) {
    if (!widget.modeLebalma) {
      if (calcul.aUnResteAPayer) {
        setState(() {
          _erreur =
              "En mode Normal, le montant reçu doit couvrir le total. Passez en Lebalma pour un crédit.";
        });
        return;
      }
      Navigator.of(context).pop(
        SaisieEncaissement(
          calcul: calcul,
          idsPrioritaires: List<String>.from(_idsPrioritaires),
        ),
      );
      return;
    }

    // mode Lebalma : si tout est paye, aucune dette n'est creee et le client est facultatif
    if (!calcul.aUnResteAPayer) {
      final selectionne = _clientSelectionne;
      Navigator.of(context).pop(
        SaisieEncaissement(
          calcul: calcul,
          clientIdExistant: selectionne?.client.id,
          clientNom: selectionne?.client.nom,
          clientTelephone: selectionne?.client.telephone,
          idsPrioritaires: List<String>.from(_idsPrioritaires),
        ),
      );
      return;
    }

    final selectionne = _clientSelectionne;
    if (!_estNouveauClient && selectionne != null) {
      Navigator.of(context).pop(
        SaisieEncaissement(
          calcul: calcul,
          clientIdExistant: selectionne.client.id,
          clientNom: selectionne.client.nom,
          clientTelephone: selectionne.client.telephone,
          idsPrioritaires: List<String>.from(_idsPrioritaires),
          echeance: _echeance,
        ),
      );
      return;
    }

    final nom = _clientNom.text.trim();
    final tel = _clientTelephone.text.trim();
    if (nom.isEmpty || GererLeCredit.normaliserTelephone(tel).isEmpty) {
      setState(() {
        _erreur = "Choisissez un client ou saisissez son nom et son téléphone.";
      });
      return;
    }
    final doublon = _trouverDoublonTelephone(tel);
    if (doublon != null) {
      setState(() {
        _clientIdSelectionne = doublon.client.id;
        _estNouveauClient = false;
        _infoDoublon =
            "Ce numéro appartient déjà à ${doublon.client.nom}. Ce client a été sélectionné.";
        _erreur = null;
      });
      return;
    }
    Navigator.of(context).pop(
      SaisieEncaissement(
        calcul: calcul,
        clientNom: nom,
        clientTelephone: tel,
        idsPrioritaires: List<String>.from(_idsPrioritaires),
        echeance: _echeance,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    final calcul = _calculer();
    final payeAffiche = _montantPayeEffectif(calcul);
    String titre = "Encaissement normal";
    if (widget.modeLebalma) {
      titre = "Encaissement Lebalma";
    }

    return Padding(
      padding: EdgeInsets.only(
        left: ESPACE_16,
        right: ESPACE_16,
        bottom: MediaQuery.viewInsetsOf(context).bottom + ESPACE_16,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    titre,
                    style: JetonsTypographie.titre2.copyWith(color: jetons.texte),
                  ),
                ),
                if (widget.modeLebalma && widget.surOuvrirCahier != null)
                  TextButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      widget.surOuvrirCahier!();
                    },
                    icon: const Icon(Icons.menu_book_outlined, size: 18),
                    label: const Text("Cahier"),
                  ),
              ],
            ),
            const SizedBox(height: ESPACE_4),
            Text(
              "Total à payer : ${widget.total.formater()}",
              style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
            ),
            const SizedBox(height: ESPACE_12),
            if (widget.modeLebalma) ...[
              _sectionClient(jetons),
              const SizedBox(height: ESPACE_12),
              Text(
                "Cochez les articles payés (le montant reçu s'ajuste) :",
                style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
              ),
              const SizedBox(height: ESPACE_4),
              for (final ligne in calcul.repartition)
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: _idsPrioritaires.contains(ligne.declinaisonId),
                  onChanged: (coche) => _basculerPriorite(ligne.declinaisonId, coche ?? false),
                  title: Text(ligne.libelle),
                  subtitle: Text(
                    "${ligne.montantPaye.formater()} / ${ligne.montantLigne.formater()}",
                  ),
                  secondary: _pastilleLigne(ligne.statut),
                ),
              const SizedBox(height: ESPACE_8),
            ],
            TextField(
              controller: _montantRecu,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {
                _erreur = null;
              }),
              decoration: const InputDecoration(
                labelText: "Montant reçu (FCFA)",
              ),
            ),
            const SizedBox(height: ESPACE_12),
            if (calcul.monnaieARendre.francs > 0)
              PastilleStatut(
                texte: "Monnaie à rendre : ${calcul.monnaieARendre.formater()}",
                type: TypeDePastille.succes,
              ),
            if (widget.modeLebalma) ...[
              Container(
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
                      "Payé ${payeAffiche.formater()}. Reste à payer ${calcul.resteAPayer.formater()}.",
                      style: JetonsTypographie.titre3.copyWith(color: jetons.texte),
                    ),
                    if (!calcul.aUnResteAPayer)
                      Padding(
                        padding: const EdgeInsets.only(top: ESPACE_4),
                        child: Text(
                          "Tout est payé : aucune dette ne sera créée.",
                          style: JetonsTypographie.corpsPetit.copyWith(color: jetons.succes),
                        ),
                      ),
                  ],
                ),
              ),
              if (calcul.aUnResteAPayer) ...[
                const SizedBox(height: ESPACE_8),
                _selecteurEcheance(jetons),
              ],
            ],
            if (_erreur != null) ...[
              const SizedBox(height: ESPACE_8),
              BandeauErreur(message: _erreur!),
            ],
            const SizedBox(height: ESPACE_16),
            BoutonPrincipal(
              libelle: _libelleBouton(calcul),
              auClic: () => _valider(calcul),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionClient(JetonsCouleurs jetons) {
    final selectionne = _clientSelectionne;
    final filtres = _clientsFiltres();
    return Material(
      color: jetons.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(RAYON_CARTE),
        side: BorderSide(color: jetons.bordure),
      ),
      child: Padding(
        padding: const EdgeInsets.all(ESPACE_12),
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  "Client",
                  style: JetonsTypographie.titre3.copyWith(color: jetons.texte),
                ),
              ),
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    _estNouveauClient = !_estNouveauClient;
                    if (_estNouveauClient) {
                      _clientIdSelectionne = null;
                    }
                    _infoDoublon = null;
                    _erreur = null;
                  });
                },
                icon: Icon(_iconeBoutonClient(), size: 18),
                label: Text(_libelleBoutonClient()),
              ),
            ],
          ),
          if (_infoDoublon != null) ...[
            const SizedBox(height: ESPACE_4),
            PastilleStatut(texte: _infoDoublon!, type: TypeDePastille.avertissement),
          ],
          if (!_estNouveauClient && selectionne != null) ...[
            const SizedBox(height: ESPACE_8),
            Container(
              padding: const EdgeInsets.all(ESPACE_8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(RAYON_CHAMP),
                border: Border.all(color: jetons.primaire),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          selectionne.client.nom,
                          style: JetonsTypographie.titre3.copyWith(color: jetons.texte),
                        ),
                        Text(
                          selectionne.client.telephone,
                          style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
                        ),
                        const SizedBox(height: ESPACE_4),
                        Text(
                          _texteSoldeEtPlafond(selectionne),
                          style: JetonsTypographie.corpsPetit.copyWith(color: jetons.primaireTexte),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: "Changer de client",
                    onPressed: () {
                      setState(() {
                        _clientIdSelectionne = null;
                        _infoDoublon = null;
                      });
                    },
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
          ] else if (_estNouveauClient) ...[
            const SizedBox(height: ESPACE_8),
            TextField(
              controller: _clientNom,
              textCapitalization: TextCapitalization.words,
              onChanged: (_) => setState(() {
                _erreur = null;
              }),
              decoration: const InputDecoration(
                labelText: "Nom du client (obligatoire)",
              ),
            ),
            const SizedBox(height: ESPACE_8),
            TextField(
              controller: _clientTelephone,
              keyboardType: TextInputType.phone,
              onChanged: (_) => setState(() {
                _erreur = null;
                _infoDoublon = null;
              }),
              decoration: const InputDecoration(
                labelText: "Téléphone (ex. +221 77 123 45 67)",
              ),
            ),
            const SizedBox(height: ESPACE_4),
            Text(
              _textePlafondNouveau(),
              style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
            ),
          ] else ...[
            const SizedBox(height: ESPACE_8),
            TextField(
              controller: _rechercheClient,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: "Rechercher par nom ou téléphone",
                prefixIcon: Icon(Icons.search),
              ),
            ),
            const SizedBox(height: ESPACE_8),
            if (filtres.isEmpty)
              Text(
                "Aucun client trouvé. Touchez « Nouveau client ».",
                style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
              )
            else
              for (final resume in filtres)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.person_outline),
                  title: Text(resume.client.nom),
                  subtitle: Text(
                    "${resume.client.telephone} · Doit ${resume.soldeTotal.formater()}",
                  ),
                  onTap: () {
                    setState(() {
                      _clientIdSelectionne = resume.client.id;
                      _rechercheClient.clear();
                      _infoDoublon = null;
                      _erreur = null;
                    });
                  },
                ),
          ],
        ],
      ),
      ),
    );
  }

  Widget _selecteurEcheance(JetonsCouleurs jetons) {
    final echeance = _echeance;
    String libelle = "Date d'échéance (facultative)";
    if (echeance != null) {
      final date = DateCalendaire.depuis(echeance);
      libelle = "Échéance : ${date.formaterFrancais()}";
    }
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _choisirEcheance,
            icon: const Icon(Icons.calendar_today_outlined, size: 18),
            label: Text(libelle),
          ),
        ),
        if (echeance != null)
          IconButton(
            tooltip: "Retirer l'échéance",
            onPressed: () => setState(() => _echeance = null),
            icon: const Icon(Icons.close),
          ),
      ],
    );
  }

  String _texteSoldeEtPlafond(ResumeClient resume) {
    final plafond = resume.client.plafondCredit;
    if (plafond.francs == 0) {
      return "Déjà dû : ${resume.soldeTotal.formater()} · Plafond : 0 F (accord gérant requis)";
    }
    return "Déjà dû : ${resume.soldeTotal.formater()} · Plafond : ${plafond.formater()}";
  }

  String _textePlafondNouveau() {
    if (widget.plafondParDefaut.francs == 0) {
      return "Plafond par défaut : 0 F (accord du gérant requis pour un crédit).";
    }
    return "Plafond par défaut : ${widget.plafondParDefaut.formater()}.";
  }

  Montant _montantPayeEffectif(CalculEncaissement calcul) {
    if (calcul.montantRecu.francs > calcul.total.francs) {
      return calcul.total;
    }
    return calcul.montantRecu;
  }

  String _libelleBouton(CalculEncaissement calcul) {
    if (widget.modeLebalma && calcul.aUnResteAPayer) {
      return "Enregistrer le Lebalma";
    }
    return "Confirmer l'encaissement";
  }

  IconData _iconeBoutonClient() {
    if (_estNouveauClient) {
      return Icons.search;
    }
    return Icons.person_add_outlined;
  }

  String _libelleBoutonClient() {
    if (_estNouveauClient) {
      return "Choisir un client";
    }
    return "Nouveau client";
  }

  Widget _pastilleLigne(StatutLignePaiement statut) {
    switch (statut) {
      case StatutLignePaiement.payee:
        return const PastilleStatut(texte: "Payée", type: TypeDePastille.succes);
      case StatutLignePaiement.enPartie:
        return const PastilleStatut(texte: "En partie", type: TypeDePastille.avertissement);
      case StatutLignePaiement.aCredit:
        return const PastilleStatut(texte: "À crédit", type: TypeDePastille.erreur);
    }
  }
}
