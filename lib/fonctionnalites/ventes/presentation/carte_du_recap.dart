import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/tableau_de_bord/presentation/controleur_d_accueil.dart";
import "package:go_mystock/fonctionnalites/ventes/donnees/lecteur_du_recap.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";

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
        onTap: () => _voirLaListe(context, bilan),
      ),
    );
  }

  void _voirLaListe(BuildContext context, BilanDuJour bilan) {
    showModalBottomSheet<void>(
      context: context,
      builder: (_) {
        if (bilan.ventes.isEmpty) {
          return const SizedBox(
            height: 120,
            child: Center(child: Text("Aucune vente à signaler aujourd'hui.")),
          );
        }
        return ListView(
          children: [for (final vente in bilan.ventes) _ligne(vente)],
        );
      },
    );
  }

  Widget _ligne(VenteSignalee vente) {
    final heure = vente.heure.toLocal();
    final minutes = heure.minute.toString().padLeft(2, "0");
    var motif = "Prix négocié";
    if (vente.recap.ventesAPerte > 0) {
      motif = "À perte";
    }
    return ListTile(
      title: Text("${heure.hour} h $minutes · ${vente.total.formater()}"),
      subtitle: Text(motif),
    );
  }
}
