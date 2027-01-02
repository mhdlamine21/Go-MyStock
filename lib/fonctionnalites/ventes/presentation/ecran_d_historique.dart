import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/authentification/presentation/libelles_de_role.dart";
import "package:go_mystock/fonctionnalites/facturation/domaine/entites/facture.dart";
import "package:go_mystock/fonctionnalites/facturation/presentation/ecran_de_facture.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente_consultee.dart";
import "package:go_mystock/fonctionnalites/ventes/presentation/composants_de_caisse.dart";
import "package:go_mystock/fonctionnalites/ventes/presentation/controleur_d_historique.dart";
import "package:go_mystock/fonctionnalites/ventes/presentation/etat_d_historique.dart";
import "package:go_mystock/fonctionnalites/ventes/presentation/feuille_d_annulation.dart";
import "package:go_mystock/fonctionnalites/ventes/presentation/formatage_d_historique.dart";
import "package:go_mystock/noyau/composants/bandeau_erreur.dart";
import "package:go_mystock/noyau/composants/etat_vide.dart";
import "package:go_mystock/noyau/composants/nom_icone.dart";
import "package:go_mystock/noyau/composants/pastille_statut.dart";
import "package:go_mystock/noyau/composants/squelette.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/securite/politique_de_permissions.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/theme/classe_de_largeur.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";

// ventes du jour : le gerant peut annuler une vente, les autres la consultent
class EcranDHistorique extends ConsumerStatefulWidget {
  const EcranDHistorique({super.key});

  @override
  ConsumerState<EcranDHistorique> createState() => _EtatEcranDHistorique();
}

class _EtatEcranDHistorique extends ConsumerState<EcranDHistorique> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(fournisseurControleurDHistorique.notifier).charger());
  }

  Future<void> _ouvrirFacture(VenteConsultee vente, String boutiqueId) async {
    final base = ref.read(fournisseurBaseLocale);
    final boutique = await (base.select(base.boutiques)
          ..where((table) => table.id.equals(boutiqueId)))
        .getSingleOrNull();
    final utilisateur = await (base.select(base.utilisateurs)
          ..where((table) => table.id.equals(vente.utilisateurId)))
        .getSingleOrNull();
    final session = ref.read(fournisseurSession);
    final nomBoutique = boutique?.nom ?? "Go MyStock";
    final nomCaissier = utilisateur?.nom ?? session?.nomAffiche;
    final roleCaissier = LibellesDeRole.pour(utilisateur?.role ?? session?.role ?? Role.vendeur);
    final facture = FactureBoutique(
      numero: vente.id,
      nomBoutique: nomBoutique,
      nomClient: "Client comptoir",
      nomCaissier: nomCaissier,
      roleCaissier: roleCaissier,
      dateEmission: vente.creeLe,
      montantPaye: vente.total,
      lignes: [
        for (final ligne in vente.lignes)
          LigneDeFacture(
            libelle: ligne.libelle,
            quantite: ligne.quantite.unites,
            prixUnitaire: ligne.totalLigne.fois(
              ligne.diviseurDePrix,
              diviseur: ligne.quantite.unites,
            ),
            diviseurDePrix: ligne.diviseurDePrix,
            unite: FormatageDHistorique.quantite(
              ligne.quantite,
              ligne.diviseurDePrix,
              ligne.unite,
            ),
            totalConvenu: ligne.totalLigne,
          ),
      ],
    );
    if (!mounted) {
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => EcranDeFacture(facture: facture)),
    );
  }

  void _ouvrirLAnnulation(VenteConsultee vente) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => FeuilleDAnnulation(vente: vente),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(fournisseurSession);
    if (session == null) {
      return const Scaffold(
        body: EtatVide(
          icone: NomIcone.cadenas,
          titre: "Connexion requise",
          message: "Connectez-vous pour voir les ventes.",
        ),
      );
    }
    ref.listen<EtatDHistorique>(fournisseurControleurDHistorique, (_, nouveau) {
      final succes = nouveau.messageDeSucces;
      if (succes != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(succes)));
        ref.read(fournisseurControleurDHistorique.notifier).effacerMessages();
      }
    });
    final etat = ref.watch(fournisseurControleurDHistorique);
    final peutAnnuler = PolitiqueDePermissions.autorise(session.role, Permission.annulerVente);
    final marge = ClasseDeLargeur.depuisLargeur(MediaQuery.sizeOf(context).width).margeEcran;
    return Scaffold(
      appBar: AppBar(title: const Text("Ventes du jour")),
      body: Padding(
        padding: EdgeInsets.all(marge),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _resume(etat),
            const SizedBox(height: ESPACE_12),
            if (etat.messageDErreur != null) ...[
              BandeauErreur(message: etat.messageDErreur!),
              const SizedBox(height: ESPACE_8),
            ],
            Expanded(child: _liste(etat, peutAnnuler, session.boutiqueId)),
          ],
        ),
      ),
    );
  }

  Widget _resume(EtatDHistorique etat) {
    final jetons = context.jetons;
    final nombre = etat.nombreDeVentesValidees;
    var pluriel = "";
    if (nombre > 1) {
      pluriel = "s";
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          etat.totalDuJour.formater(),
          style: JetonsTypographie.chiffreKpi.copyWith(color: jetons.texte),
        ),
        Text(
          "$nombre vente$pluriel validée$pluriel aujourd'hui",
          style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
        ),
      ],
    );
  }

  Widget _liste(EtatDHistorique etat, bool peutAnnuler, String boutiqueId) {
    if (etat.estEnChargement) {
      return ListView(
        children: const [
          Squelette(hauteur: 72),
          SizedBox(height: ESPACE_8),
          Squelette(hauteur: 72),
          SizedBox(height: ESPACE_8),
          Squelette(hauteur: 72),
        ],
      );
    }
    if (etat.ventes.isEmpty) {
      return const EtatVide(
        icone: NomIcone.recu,
        titre: "Aucune vente aujourd'hui",
        message: "Les ventes de la journée apparaissent ici dès la première encaissée.",
      );
    }
    return ListView.separated(
      itemCount: etat.ventes.length,
      separatorBuilder: (_, _) => const SizedBox(height: ESPACE_8),
      itemBuilder: (_, index) {
        final vente = etat.ventes[index];
        return _TuileDeVente(
          vente: vente,
          surFacture: () => _ouvrirFacture(vente, boutiqueId),
          surAnnulation: _actionPour(vente, peutAnnuler),
        );
      },
    );
  }

  VoidCallback? _actionPour(VenteConsultee vente, bool peutAnnuler) {
    if (!peutAnnuler || vente.estAnnulee) {
      return null;
    }
    return () => _ouvrirLAnnulation(vente);
  }
}

class _TuileDeVente extends StatelessWidget {
  const _TuileDeVente({
    required this.vente,
    required this.surFacture,
    required this.surAnnulation,
  });

  final VenteConsultee vente;
  final VoidCallback surFacture;
  final VoidCallback? surAnnulation;

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    var couleurDuTotal = jetons.texte;
    if (vente.estAnnulee) {
      couleurDuTotal = jetons.texteDoux;
    }
    var styleDuTotal = JetonsTypographie.titre3.copyWith(color: couleurDuTotal);
    if (vente.estAnnulee) {
      styleDuTotal = styleDuTotal.copyWith(decoration: TextDecoration.lineThrough);
    }
    return Container(
      padding: const EdgeInsets.all(ESPACE_12),
      decoration: BoxDecoration(
        color: jetons.surface,
        borderRadius: BorderRadius.circular(RAYON_CARTE),
        border: Border.all(color: jetons.bordure),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                FormatageDHistorique.heure(vente.creeLe),
                style: JetonsTypographie.titre3.copyWith(color: jetons.texte),
              ),
              const SizedBox(width: ESPACE_8),
              Text(
                SelecteurDeModeDePaiement.libelle(vente.modeDePaiement),
                style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
              ),
              const Spacer(),
              Text(vente.total.formater(), style: styleDuTotal),
            ],
          ),
          const SizedBox(height: ESPACE_4),
          Text(
            FormatageDHistorique.resume(vente),
            style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
          ),
          if (vente.estAnnulee || vente.remiseApprouveePar != null) ...[
            const SizedBox(height: ESPACE_8),
            Wrap(
              spacing: ESPACE_8,
              runSpacing: ESPACE_4,
              children: [
                if (vente.estAnnulee)
                  const PastilleStatut(texte: "Annulée", type: TypeDePastille.neutre),
                if (vente.remiseApprouveePar != null)
                  const PastilleStatut(texte: "Remise approuvée", type: TypeDePastille.info),
              ],
            ),
          ],
          const SizedBox(height: ESPACE_8),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: ESPACE_8,
            children: [
              if (!vente.estAnnulee)
                TextButton.icon(
                  onPressed: surFacture,
                  icon: const Icon(Icons.receipt_long_outlined, size: 18),
                  label: const Text("Facture"),
                ),
              if (surAnnulation != null)
                TextButton(onPressed: surAnnulation, child: const Text("Annuler la vente")),
            ],
          ),
        ],
      ),
    );
  }
}
