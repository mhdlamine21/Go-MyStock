import "package:go_mystock/fonctionnalites/rapports/domaine/depots/depot_de_rapports.dart";
import "package:go_mystock/fonctionnalites/rapports/domaine/entites/periode_de_rapport.dart";
import "package:go_mystock/fonctionnalites/rapports/domaine/entites/rapport.dart";
import "package:go_mystock/fonctionnalites/rapports/domaine/services/calculateur_de_rapports.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/depots/depot_de_ventes.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/erreurs_de_vente.dart";
import "package:go_mystock/noyau/securite/politique_de_permissions.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/resultat.dart";

// chaque role voit sa part : les ventes pour qui vend, les pertes pour qui gere le stock
class ConsulterRapports {
  ConsulterRapports({
    required DepotDeVentes depotDeVentes,
    required DepotDeRapports depotDeRapports,
    required Horloge horloge,
  }) : _depotDeVentes = depotDeVentes,
       _depotDeRapports = depotDeRapports,
       _horloge = horloge;

  final DepotDeVentes _depotDeVentes;
  final DepotDeRapports _depotDeRapports;
  final Horloge _horloge;

  Future<Resultat<RapportDeBoutique>> executer({
    required String boutiqueId,
    required Role role,
    required PeriodeDeRapport periode,
    String? utilisateurId,
  }) async {
    final voitLesVentes = PolitiqueDePermissions.autorise(role, Permission.vendre);
    final voitLesPertes = PolitiqueDePermissions.autorise(role, Permission.declarerPerte);
    if (!voitLesVentes && !voitLesPertes) {
      return const Echec<RapportDeBoutique>(PermissionRefusee("ce role ne voit aucun rapport"));
    }

    final aujourdhui = _horloge.aujourdhui();
    final debut = periode.debut(aujourdhui);
    final fin = periode.fin(aujourdhui);

    RapportDeVentes? ventes;
    if (voitLesVentes) {
      var lues = await _depotDeVentes.ventesDepuis(boutiqueId: boutiqueId, debut: debut);
      // un vendeur ne voit que ses propres ventes
      if (role == Role.vendeur && utilisateurId != null) {
        lues = [
          for (final vente in lues)
            if (vente.utilisateurId == utilisateurId) vente,
        ];
      }
      ventes = CalculateurDeRapports.ventes(ventes: lues, debut: debut, fin: fin);
    }

    RapportDePertes? pertes;
    if (voitLesPertes) {
      final sorties = await _depotDeRapports.sortiesPerdues(
        boutiqueId: boutiqueId,
        debut: debut,
        fin: fin,
      );
      pertes = CalculateurDeRapports.pertes(
        sorties: sorties,
        peutVoirLesCouts: PolitiqueDePermissions.autorise(role, Permission.voirPrixAchat),
      );
    }
    return Succes<RapportDeBoutique>(
      RapportDeBoutique(periode: periode, ventes: ventes, pertes: pertes),
    );
  }
}
