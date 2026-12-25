import "package:go_mystock/fonctionnalites/stock/domaine/entites/mouvement_de_stock.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/depots/depot_de_ventes.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/demande_d_annulation.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/erreurs_de_vente.dart";
import "package:go_mystock/noyau/identifiants/generateur_d_identifiants.dart";
import "package:go_mystock/noyau/securite/politique_de_permissions.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/resultat.dart";

// annuler ne supprime rien : la vente passe a annulee et le stock est remis lot par lot
// par des mouvements inverses, avec le motif et le gerant qui approuve
class AnnulerVente {
  AnnulerVente({
    required DepotDeVentes depotDeVentes,
    required Horloge horloge,
    required GenerateurDIdentifiants generateur,
  }) : _depotDeVentes = depotDeVentes,
       _horloge = horloge,
       _generateur = generateur;

  final DepotDeVentes _depotDeVentes;
  final Horloge _horloge;
  final GenerateurDIdentifiants _generateur;

  // le montant rendu au client, pour l'afficher au gerant
  Future<Resultat<Montant>> executer(DemandeDAnnulation demande) async {
    if (!PolitiqueDePermissions.autorise(demande.role, Permission.annulerVente)) {
      return const Echec<Montant>(PermissionRefusee("seul un gerant peut annuler une vente"));
    }
    final motif = demande.motif.trim();
    if (motif.isEmpty) {
      return const Echec<Montant>(AnnulationInvalide("le motif est obligatoire"));
    }

    final vente = await _depotDeVentes.trouverVente(demande.venteId);
    if (vente == null) {
      return const Echec<Montant>(VenteIntrouvable());
    }
    if (vente.estAnnulee) {
      return const Echec<Montant>(VenteDejaAnnulee());
    }

    final sorties = await _depotDeVentes.mouvementsDeLaVente(demande.venteId);
    if (sorties.isEmpty) {
      return const Echec<Montant>(AnnulationInvalide("cette vente n'a aucune sortie de stock"));
    }

    // identifiant deterministe : une vente ne peut etre annulee qu'une fois, meme apres un rejeu
    final operationId = "annulation-${demande.venteId}";
    final maintenant = _horloge.maintenant();
    final mouvements = <MouvementDeStock>[];
    for (final sortie in sorties) {
      final creation = MouvementDeStock.creer(
        id: _generateur.suivant(),
        boutiqueId: sortie.boutiqueId,
        emplacementId: sortie.emplacementId,
        declinaisonId: sortie.declinaisonId,
        lotId: sortie.lotId,
        type: TypeDeMouvement.annulationDeVente,
        variation: -sortie.variation,
        horodatage: maintenant,
        utilisateurId: demande.utilisateurId,
        operationId: operationId,
        motif: motif,
      );
      final erreur = creation.erreurOuNull;
      if (erreur != null) {
        return Echec<Montant>(erreur);
      }
      mouvements.add(creation.valeurOuNull!);
    }

    await _depotDeVentes.enregistrerAnnulation(
      venteId: demande.venteId,
      operationId: operationId,
      mouvements: mouvements,
    );
    return Succes<Montant>(vente.total);
  }
}
