import "package:go_mystock/fonctionnalites/pertes/domaine/entites/demande_de_perte.dart";
import "package:go_mystock/fonctionnalites/pertes/domaine/entites/erreurs_de_perte.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/depots/depot_de_stock.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/erreurs_de_stock.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/lot.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/mouvement_de_stock.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/services/allocateur_fefo.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/erreurs_de_vente.dart";
import "package:go_mystock/noyau/identifiants/generateur_d_identifiants.dart";
import "package:go_mystock/noyau/securite/politique_de_permissions.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/erreur_metier.dart";
import "package:go_mystock/noyau/types/resultat.dart";

// contrairement a la vente, une perte ne depasse jamais le stock : l'ecart se corrige
// par un inventaire
class DeclarerPerte {
  DeclarerPerte({
    required DepotDeStock depotDeStock,
    required Horloge horloge,
    required GenerateurDIdentifiants generateur,
  }) : _depotDeStock = depotDeStock,
       _horloge = horloge,
       _generateur = generateur;

  static const Set<TypeDeMouvement> TYPES_AUTORISES = {
    TypeDeMouvement.perte,
    TypeDeMouvement.casse,
    TypeDeMouvement.don,
  };

  final DepotDeStock _depotDeStock;
  final Horloge _horloge;
  final GenerateurDIdentifiants _generateur;

  Future<Resultat<List<MouvementDeStock>>> executer(DemandeDePerte demande) async {
    final erreur = _verifier(demande);
    if (erreur != null) {
      return Echec<List<MouvementDeStock>>(erreur);
    }

    final lots = await _depotDeStock.lotsDisponibles(demande.declinaisonId);
    final sorties = _repartir(demande, lots);
    final erreurRepartition = sorties.erreurOuNull;
    if (erreurRepartition != null) {
      return Echec<List<MouvementDeStock>>(erreurRepartition);
    }

    final maintenant = _horloge.maintenant();
    final mouvements = <MouvementDeStock>[];
    for (final sortie in sorties.valeurOuNull!) {
      final creation = MouvementDeStock.creer(
        id: _generateur.suivant(),
        boutiqueId: demande.boutiqueId,
        emplacementId: demande.emplacementId,
        declinaisonId: demande.declinaisonId,
        lotId: sortie.lotId,
        type: demande.type,
        variation: -sortie.quantite,
        horodatage: maintenant,
        utilisateurId: demande.utilisateurId,
        operationId: demande.operationId,
        motif: demande.motif.trim(),
      );
      final erreurMouvement = creation.erreurOuNull;
      if (erreurMouvement != null) {
        return Echec<List<MouvementDeStock>>(erreurMouvement);
      }
      mouvements.add(creation.valeurOuNull!);
    }

    await _depotDeStock.enregistrerOperation(
      operationId: demande.operationId,
      mouvements: mouvements,
    );
    return Succes<List<MouvementDeStock>>(mouvements);
  }

  ErreurMetier? _verifier(DemandeDePerte demande) {
    if (!PolitiqueDePermissions.autorise(demande.role, Permission.declarerPerte)) {
      return const PermissionRefusee("ce role ne peut pas declarer de perte");
    }
    if (!TYPES_AUTORISES.contains(demande.type)) {
      return const PerteInvalide("le type doit etre perte, casse ou don");
    }
    if (!demande.quantite.estPositive) {
      return const PerteInvalide("la quantite doit etre positive");
    }
    if (demande.motif.trim().isEmpty) {
      return const PerteInvalide("le motif est obligatoire");
    }
    return null;
  }

  Resultat<List<LigneDAllocation>> _repartir(DemandeDePerte demande, List<LotDisponible> lots) {
    final lotId = demande.lotId;
    if (lotId != null) {
      return _surUnLot(demande, lots, lotId);
    }

    final plan = AllocateurFefo.allouer(
      lots: lots,
      demandee: demande.quantite,
      aujourdhui: _horloge.aujourdhui(),
      autoriserLotsExpires: true,
    );
    final erreurPlan = plan.erreurOuNull;
    if (erreurPlan != null) {
      return Echec<List<LigneDAllocation>>(erreurPlan);
    }
    final planValide = plan.valeurOuNull!;
    if (planValide.aUnDepassement) {
      return const Echec<List<LigneDAllocation>>(
        StockInsuffisant("la quantite depasse le stock disponible"),
      );
    }
    return Succes<List<LigneDAllocation>>(planValide.lignes);
  }

  Resultat<List<LigneDAllocation>> _surUnLot(
    DemandeDePerte demande,
    List<LotDisponible> lots,
    String lotId,
  ) {
    for (final lotDisponible in lots) {
      if (lotDisponible.lot.id != lotId) {
        continue;
      }
      if (lotDisponible.stock < demande.quantite) {
        return const Echec<List<LigneDAllocation>>(
          StockInsuffisant("la quantite depasse le stock de ce lot"),
        );
      }
      return Succes<List<LigneDAllocation>>([
        LigneDAllocation(lotId: lotId, quantite: demande.quantite),
      ]);
    }
    return const Echec<List<LigneDAllocation>>(LotInconnu("ce lot n'existe pas pour ce produit"));
  }
}
