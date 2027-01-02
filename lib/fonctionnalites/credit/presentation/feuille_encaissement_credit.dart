import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/credit/domaine/services/calculateur_encaissement_credit.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/ligne_de_panier.dart";
import "package:go_mystock/noyau/composants/bandeau_erreur.dart";
import "package:go_mystock/noyau/composants/bouton_principal.dart";
import "package:go_mystock/noyau/composants/pastille_statut.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";
import "package:go_mystock/noyau/types/montant.dart";

final class SaisieEncaissement {
  const SaisieEncaissement({
    required this.calcul,
    this.clientNom,
    this.clientTelephone,
    this.idsPrioritaires = const [],
  });

  final CalculEncaissement calcul;
  final String? clientNom;
  final String? clientTelephone;
  final List<String> idsPrioritaires;
}

// feuille d'encaissement : montant recu (pre-rempli avec total), monnaie / reste a payer,
// client obligatoire si credit, et repartition par ligne (payee / en partie / a credit)
class FeuilleEncaissementCredit extends ConsumerStatefulWidget {
  const FeuilleEncaissementCredit({
    super.key,
    required this.total,
    required this.lignes,
  });

  final Montant total;
  final List<LigneDePanier> lignes;

  @override
  ConsumerState<FeuilleEncaissementCredit> createState() => _EtatFeuilleEncaissementCredit();
}

class _EtatFeuilleEncaissementCredit extends ConsumerState<FeuilleEncaissementCredit> {
  late final TextEditingController _montantRecu;
  final TextEditingController _clientNom = TextEditingController();
  final TextEditingController _clientTelephone = TextEditingController();
  final List<String> _idsPrioritaires = [];
  String? _erreur;

  @override
  void initState() {
    super.initState();
    _montantRecu = TextEditingController(text: "${widget.total.francs}");
  }

  @override
  void dispose() {
    _montantRecu.dispose();
    _clientNom.dispose();
    _clientTelephone.dispose();
    super.dispose();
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

  void _basculerPriorite(String declinaisonId, bool estCoche) {
    setState(() {
      if (estCoche) {
        if (!_idsPrioritaires.contains(declinaisonId)) {
          _idsPrioritaires.add(declinaisonId);
        }
      } else {
        _idsPrioritaires.remove(declinaisonId);
      }
    });
  }

  void _valider(CalculEncaissement calcul) {
    if (calcul.aUnResteAPayer) {
      if (_clientNom.text.trim().isEmpty || _clientTelephone.text.trim().isEmpty) {
        setState(() {
          _erreur = "Saisissez le nom et le téléphone du client pour le reste à payer.";
        });
        return;
      }
    }
    Navigator.of(context).pop(
      SaisieEncaissement(
        calcul: calcul,
        clientNom: _clientNom.text.trim(),
        clientTelephone: _clientTelephone.text.trim(),
        idsPrioritaires: List<String>.from(_idsPrioritaires),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    final calcul = _calculer();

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
            Text(
              "Encaissement",
              style: JetonsTypographie.titre2.copyWith(color: jetons.texte),
            ),
            const SizedBox(height: ESPACE_4),
            Text(
              "Total à payer : ${widget.total.formater()}",
              style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
            ),
            const SizedBox(height: ESPACE_12),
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
            if (calcul.aUnResteAPayer) ...[
              PastilleStatut(
                texte: "Reste à payer (crédit) : ${calcul.resteAPayer.formater()}",
                type: TypeDePastille.avertissement,
              ),
              const SizedBox(height: ESPACE_12),
              TextField(
                controller: _clientNom,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: "Nom du client (obligatoire)",
                ),
              ),
              const SizedBox(height: ESPACE_8),
              TextField(
                controller: _clientTelephone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: "Téléphone du client (obligatoire)",
                ),
              ),
              const SizedBox(height: ESPACE_12),
              Text(
                "Cochez les articles payés en premier :",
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
            ],
            if (_erreur != null) ...[
              const SizedBox(height: ESPACE_8),
              BandeauErreur(message: _erreur!),
            ],
            const SizedBox(height: ESPACE_16),
            BoutonPrincipal(
              libelle: "Confirmer l'encaissement",
              auClic: () => _valider(calcul),
            ),
          ],
        ),
      ),
    );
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
