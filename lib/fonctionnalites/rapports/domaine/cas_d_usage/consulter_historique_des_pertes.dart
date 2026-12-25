import "package:go_mystock/fonctionnalites/rapports/domaine/depots/depot_de_rapports.dart";
import "package:go_mystock/fonctionnalites/rapports/domaine/entites/declaration_de_perte.dart";
import "package:go_mystock/fonctionnalites/rapports/domaine/entites/periode_de_rapport.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/erreurs_de_vente.dart";
import "package:go_mystock/noyau/securite/politique_de_permissions.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/resultat.dart";

// qui a declare quoi, quand et pourquoi : reserve a ceux qui declarent des pertes
// la valeur d'achat est retiree pour un role qui ne voit pas les prix d'achat
class ConsulterHistoriqueDesPertes {
  ConsulterHistoriqueDesPertes({
    required DepotDeRapports depotDeRapports,
    required Horloge horloge,
  }) : _depotDeRapports = depotDeRapports,
       _horloge = horloge;

  final DepotDeRapports _depotDeRapports;
  final Horloge _horloge;

  Future<Resultat<List<DeclarationDePerte>>> executer({
    required String boutiqueId,
    required Role role,
    required PeriodeDeRapport periode,
  }) async {
    if (!PolitiqueDePermissions.autorise(role, Permission.declarerPerte)) {
      return const Echec<List<DeclarationDePerte>>(
        PermissionRefusee("ce role ne voit pas l'historique des pertes"),
      );
    }
    final aujourdhui = _horloge.aujourdhui();
    final declarations = await _depotDeRapports.declarationsDePertes(
      boutiqueId: boutiqueId,
      debut: periode.debut(aujourdhui),
      fin: periode.fin(aujourdhui),
    );
    if (PolitiqueDePermissions.autorise(role, Permission.voirPrixAchat)) {
      return Succes<List<DeclarationDePerte>>(declarations);
    }
    return Succes<List<DeclarationDePerte>>(
      declarations.map((declaration) => declaration.sansValeur()).toList(),
    );
  }
}
