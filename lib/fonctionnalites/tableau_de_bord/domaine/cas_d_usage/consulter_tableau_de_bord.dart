import "package:go_mystock/fonctionnalites/tableau_de_bord/domaine/depots/depot_de_situation.dart";
import "package:go_mystock/fonctionnalites/tableau_de_bord/domaine/entites/tableau_de_bord.dart";
import "package:go_mystock/fonctionnalites/tableau_de_bord/domaine/services/generateur_de_tableau_de_bord.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/erreurs_de_vente.dart";
import "package:go_mystock/noyau/securite/politique_de_permissions.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/resultat.dart";

class ConsulterTableauDeBord {
  ConsulterTableauDeBord({required DepotDeSituation depotDeSituation, required Horloge horloge})
    : _depotDeSituation = depotDeSituation,
      _horloge = horloge;

  final DepotDeSituation _depotDeSituation;
  final Horloge _horloge;

  Future<Resultat<TableauDeBord>> executer({required String boutiqueId, required Role role}) async {
    if (!PolitiqueDePermissions.autorise(role, Permission.voirProduits)) {
      return const Echec<TableauDeBord>(PermissionRefusee("ce role ne voit pas le stock"));
    }
    final jour = _horloge.aujourdhui();
    final situation = await _depotDeSituation.lire(boutiqueId: boutiqueId, jour: jour);
    final tableau = GenerateurDeTableauDeBord.generer(
      situation: situation,
      aujourdhui: jour,
      // les prix d'achat et la perte chiffree restent caches au vendeur
      peutVoirLesCouts: PolitiqueDePermissions.autorise(role, Permission.voirPrixAchat),
    );
    return Succes<TableauDeBord>(tableau);
  }
}
