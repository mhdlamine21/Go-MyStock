import "package:go_mystock/fonctionnalites/authentification/domaine/depots/depot_d_authentification.dart";
import "package:go_mystock/fonctionnalites/cloture/domaine/depots/depot_de_clotures.dart";
import "package:go_mystock/fonctionnalites/cloture/domaine/entites/cloture_de_caisse.dart";
import "package:go_mystock/fonctionnalites/cloture/domaine/entites/jour_de_cloture.dart";
import "package:go_mystock/fonctionnalites/rapports/domaine/entites/periode_de_rapport.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/erreurs_de_vente.dart";
import "package:go_mystock/noyau/securite/politique_de_permissions.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";
import "package:go_mystock/noyau/types/resultat.dart";

// le gerant relit les clotures passees : un ecart qui revient chaque jour merite une explication
class ConsulterLesClotures {
  ConsulterLesClotures({
    required DepotDeClotures depotDeClotures,
    required DepotDUtilisateurs depotDUtilisateurs,
    required Horloge horloge,
  }) : _depotDeClotures = depotDeClotures,
       _depotDUtilisateurs = depotDUtilisateurs,
       _horloge = horloge;

  final DepotDeClotures _depotDeClotures;
  final DepotDUtilisateurs _depotDUtilisateurs;
  final Horloge _horloge;

  Future<Resultat<HistoriqueDesClotures>> executer({
    required String boutiqueId,
    required Role role,
    required PeriodeDeRapport periode,
  }) async {
    if (!PolitiqueDePermissions.autorise(role, Permission.consulterClotures)) {
      return const Echec<HistoriqueDesClotures>(
        PermissionRefusee("ce role ne consulte pas les clotures"),
      );
    }
    final aujourdhui = _horloge.aujourdhui();
    final clotures = await _depotDeClotures.listerEntre(
      boutiqueId: boutiqueId,
      premierJour: periode.premierJour(aujourdhui),
      dernierJour: aujourdhui,
    );
    final utilisateurs = await _depotDUtilisateurs.listerTous(boutiqueId);
    final noms = {for (final utilisateur in utilisateurs) utilisateur.id: utilisateur.nom};

    // la liste arrive triee : la premiere cloture d'un jour est la plus recente
    final parJour = <DateCalendaire, List<ClotureDeCaisse>>{};
    for (final cloture in clotures) {
      parJour.putIfAbsent(cloture.jour, () => []).add(cloture);
    }
    final jours = <JourDeCloture>[];
    for (final duJour in parJour.values) {
      final retenue = duJour.first;
      jours.add(
        JourDeCloture(
          retenue: retenue,
          nombreDeClotures: duJour.length,
          clotureParNom: noms[retenue.utilisateurId] ?? "Utilisateur inconnu",
        ),
      );
    }
    jours.sort((premier, second) => second.retenue.jour.compareTo(premier.retenue.jour));
    return Succes<HistoriqueDesClotures>(HistoriqueDesClotures(jours: jours));
  }
}
