import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/formatage_de_stock.dart";
import "package:go_mystock/fonctionnalites/tableau_de_bord/presentation/controleur_d_accueil.dart";
import "package:go_mystock/fonctionnalites/ventes/donnees/lecteur_du_recap.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/types/quantite.dart";

final fournisseurBilanDuJour = FutureProvider.autoDispose<BilanDuJour?>((ref) async {
  // relu quand l'accueil se recharge
  ref.watch(fournisseurControleurDAccueil);
  final session = ref.watch(fournisseurSession);
  if (session == null) {
    return null;
  }
  final maintenant = ref.watch(fournisseurHorloge).maintenant();
  return LecteurDuRecap(ref.watch(fournisseurBaseLocale)).lire(
    boutiqueId: session.boutiqueId,
    role: session.role,
    depuis: DateTime.utc(maintenant.year, maintenant.month, maintenant.day),
  );
});

class CarteDuRecap extends ConsumerWidget {
  const CarteDuRecap({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final etat = ref.watch(fournisseurBilanDuJour);
    if (etat.hasError) {
      return Card(
        child: ListTile(
          title: const Text("Récapitulatif indisponible"),
          trailing: TextButton(
            onPressed: () => ref.invalidate(fournisseurBilanDuJour),
            child: const Text("Réessayer"),
          ),
        ),
      );
    }
    final bilan = etat.valueOrNull;
    if (bilan == null) {
      return const SizedBox.shrink();
    }
    final recap = bilan.recap;
    return Card(
      child: ListTile(
        title: Text(
          "Ventes négociées : ${recap.ventesNegociees} · à perte : ${recap.ventesAPerte}",
        ),
        subtitle: Text("Écart avec les prix souhaités : ${recap.ecartTotal.formater()}"),
        onTap: () {
          showModalBottomSheet<void>(
            context: context,
            builder: (_) => _ListeDesVentes(ventes: bilan.ventes),
          );
        },
      ),
    );
  }
}

class _ListeDesVentes extends StatefulWidget {
  const _ListeDesVentes({required this.ventes});

  final List<VenteSignalee> ventes;

  @override
  State<_ListeDesVentes> createState() => _EtatListeDesVentes();
}

class _EtatListeDesVentes extends State<_ListeDesVentes> {
  FiltreDuRecap _filtre = FiltreDuRecap.toutes;

  @override
  Widget build(BuildContext context) {
    final visibles = widget.ventes.where((vente) => vente.correspond(_filtre)).toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Wrap(
            spacing: 8,
            children: [
              _bouton("Toutes", FiltreDuRecap.toutes),
              _bouton("Négociées", FiltreDuRecap.negociees),
              _bouton("À perte", FiltreDuRecap.aPerte),
            ],
          ),
        ),
        Expanded(child: _liste(visibles)),
      ],
    );
  }

  Widget _bouton(String libelle, FiltreDuRecap filtre) {
    return ChoiceChip(
      label: Text(libelle),
      selected: _filtre == filtre,
      onSelected: (_) => setState(() => _filtre = filtre),
    );
  }

  Widget _liste(List<VenteSignalee> visibles) {
    if (visibles.isEmpty) {
      return const Center(child: Text("Aucune vente à signaler."));
    }
    return ListView(
      children: [
        for (final vente in visibles)
          ListTile(
            title: Text("${_heure(vente.heure)} · ${vente.total.formater()}"),
            subtitle: Text("${vente.vendeur} · ${_motif(vente)}"),
            onTap: () => _voirLeDetail(vente),
          ),
      ],
    );
  }

  String _heure(DateTime instant) {
    final local = instant.toLocal();
    final minutes = local.minute.toString().padLeft(2, "0");
    return "${local.hour} h $minutes";
  }

  String _motif(VenteSignalee vente) {
    final motifs = <String>[];
    if (vente.recap.ventesNegociees > 0) {
      motifs.add("Prix négocié");
    }
    if (vente.recap.ventesAPerte > 0) {
      motifs.add("À perte");
    }
    return motifs.join(", ");
  }

  String _detail(ArticleVendu article) {
    final ligne = article.ligne;
    var quantite = "${ligne.quantite} pièce(s)";
    var parKilo = "";
    if (ligne.diviseurDePrix != 1) {
      final unite = article.unite ?? UniteDeBase.gramme;
      quantite = FormatageDeStock.quantite(Quantite(ligne.quantite), unite);
      parKilo = " / ${unite.uniteDePrix.symbole}";
    }
    var texte = "$quantite à ${ligne.prixUnitaire.formater()}$parKilo";
    final souhaite = ligne.prixSouhaite;
    if (souhaite != null) {
      texte = "$texte\nSouhaité : ${souhaite.formater()}$parKilo";
    }
    return texte;
  }

  void _voirLeDetail(VenteSignalee vente) {
    showDialog<void>(
      context: context,
      builder: (dialogue) {
        return AlertDialog(
          title: Text("${_heure(vente.heure)} · ${vente.vendeur}"),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final article in vente.articles) ...[
                  Text(article.libelle, style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(_detail(article)),
                  const SizedBox(height: 8),
                ],
                Text("Total : ${vente.total.formater()}"),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogue).pop(),
              child: const Text("Fermer"),
            ),
          ],
        );
      },
    );
  }
}
