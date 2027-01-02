import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/fiche_de_produit.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/ligne_de_stock_produit.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/controleur_de_stock.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/formatage_de_stock.dart";
import "package:go_mystock/fonctionnalites/scan/domaine/services/codes_qr.dart";
import "package:go_mystock/fonctionnalites/scan/donnees/generateur_d_etiquettes_pdf.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/lot.dart";
import "package:printing/printing.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/services/tri_des_lots.dart";
import "package:go_mystock/noyau/composants/pastille_statut.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/securite/garde_verrouillage.dart";
import "package:go_mystock/noyau/securite/politique_de_permissions.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";
import "package:go_mystock/noyau/types/montant.dart";

class _DonneesLots {
  const _DonneesLots({required this.lots, required this.coutsParLot});

  final List<LotDisponible> lots;
  final Map<String, Montant> coutsParLot;
}

class ListeDesLots extends ConsumerStatefulWidget {
  const ListeDesLots({super.key, required this.fiche});

  final FicheDeProduit fiche;

  @override
  ConsumerState<ListeDesLots> createState() => _EtatListeDesLots();
}

class _EtatListeDesLots extends ConsumerState<ListeDesLots> {
  Future<_DonneesLots>? _chargement;
  bool _estEnRetrait = false;

  @override
  void initState() {
    super.initState();
    _recharger();
  }

  void _recharger() {
    setState(() {
      _chargement = _lire();
    });
  }

  Future<_DonneesLots> _lire() async {
    final lots = await ref
        .read(fournisseurDepotDeStock)
        .lotsDisponibles(widget.fiche.declinaisonId);
    final tries = trierLotsParExpiration(lots);
    final base = ref.read(fournisseurBaseLocale);
    final ids = tries.map((l) => l.lot.id).toSet();
    final couts = <String, Montant>{};
    if (ids.isNotEmpty) {
      final lignes = await (base.select(base.coutsLots)
            ..where((table) => table.lotId.isIn(ids)))
          .get();
      for (final ligne in lignes) {
        couts[ligne.lotId] = Montant(ligne.coutUnitaire);
      }
    }
    return _DonneesLots(lots: tries, coutsParLot: couts);
  }

  Future<void> _retirerLotExpire(LotDisponible lot) async {
    if (_estEnRetrait) {
      return;
    }
    setState(() => _estEnRetrait = true);
    final fiche = widget.fiche;
    final produit = LigneDeStockProduit(
      declinaisonId: fiche.declinaisonId,
      produitId: fiche.produitId,
      libelle: fiche.nom,
      unite: fiche.unite,
      prixDeVente: fiche.prixDeVente,
      stock: lot.stock,
      seuilDAlerte: fiche.seuilDAlerte,
    );
    final message = await ref.read(fournisseurControleurDeStock.notifier).declarerPerte(
      produit: produit,
      quantite: lot.stock,
      type: TypeDeMouvement.perte,
      motif: "Périmé",
    );
    if (!mounted) {
      return;
    }
    setState(() => _estEnRetrait = false);
    if (message != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Lot expiré retiré en perte")),
    );
    _recharger();
  }

  String _dateEntree(DateTime date) {
    final jour = date.day.toString().padLeft(2, "0");
    final mois = date.month.toString().padLeft(2, "0");
    return "$jour/$mois/${date.year}";
  }

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    final session = ref.watch(fournisseurSession);
    final peutVoirCout =
        session != null && PolitiqueDePermissions.autorise(session.role, Permission.voirPrixAchat);
    final peutRetirer =
        session != null && PolitiqueDePermissions.autorise(session.role, Permission.declarerPerte);
    final aujourdhui = ref.watch(fournisseurHorloge).aujourdhui();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: ESPACE_24),
        Text("Lots en stock", style: JetonsTypographie.titre3.copyWith(color: jetons.texte)),
        const SizedBox(height: ESPACE_8),
        FutureBuilder<_DonneesLots>(
          future: _chargement,
          builder: (context, instantane) {
            if (!instantane.hasData) {
              return const LinearProgressIndicator();
            }
            final donnees = instantane.data!;
            final actifs = donnees.lots.where((l) => l.stock.estPositive).toList();
            if (actifs.isEmpty) {
              return Text(
                "Aucun lot en stock.",
                style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
              );
            }
            final prioritaire = identifiantLotAVendreDAbord(actifs, aujourdhui);
            return Column(
              children: [
                for (final lot in actifs) ...[
                  _carteLot(
                    lot: lot,
                    cout: donnees.coutsParLot[lot.lot.id],
                    estPrioritaire: lot.lot.id == prioritaire,
                    estExpire: lot.lot.estExpire(aujourdhui),
                    peutVoirCout: peutVoirCout,
                    peutRetirer: peutRetirer,
                  ),
                  const SizedBox(height: ESPACE_8),
                ],
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _carteLot({
    required LotDisponible lot,
    required Montant? cout,
    required bool estPrioritaire,
    required bool estExpire,
    required bool peutVoirCout,
    required bool peutRetirer,
  }) {
    final jetons = context.jetons;
    final reste = FormatageDeStock.quantite(lot.stock, widget.fiche.unite);
    final entree = _dateEntree(lot.lot.dateDeReception);
    final expiration = lot.lot.datePeremption?.formaterFrancais() ?? "Sans expiration";
    var detail = "Entré le $entree · Exp. : $expiration";
    if (peutVoirCout && cout != null) {
      detail = "$detail\nCoût : ${cout.formater()} / ${widget.fiche.unite.uniteDePrix.symbole}";
    }
    VoidCallback? actionRetirer;
    if (!_estEnRetrait) {
      actionRetirer = () => _retirerLotExpire(lot);
    }
    return Container(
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
                Wrap(
                  spacing: ESPACE_8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      "${lot.lot.numeroDeLot} · $reste",
                      style: JetonsTypographie.titre3.copyWith(color: jetons.texte),
                    ),
                    if (estPrioritaire)
                      const PastilleStatut(
                        texte: "À vendre d'abord",
                        type: TypeDePastille.succes,
                      ),
                    if (estExpire)
                      const PastilleStatut(
                        texte: "Expiré",
                        type: TypeDePastille.erreur,
                      ),
                  ],
                ),
                const SizedBox(height: ESPACE_4),
                Text(detail, style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux)),
              ],
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              TextButton.icon(
                onPressed: () async {
                  final octets = await genererPdfEtiquettes([
                    EtiquetteQr(
                      nom: widget.fiche.nom,
                      code: creerQrDeLot(lot.lot.id),
                      numeroDeLot: lot.lot.numeroDeLot,
                    ),
                  ]);
                  await GardeVerrouillage.executer(
                    () => Printing.layoutPdf(
                      onLayout: (_) async => octets,
                      name: "etiquette_${lot.lot.numeroDeLot}.pdf",
                    ),
                  );
                },
                icon: const Icon(Icons.qr_code_2, size: 18),
                label: const Text("Étiquette QR"),
              ),
              if (estExpire && peutRetirer)
                TextButton.icon(
                  onPressed: actionRetirer,
                  icon: Icon(Icons.delete_outline, color: jetons.erreur),
                  label: const Text("Retirer"),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
