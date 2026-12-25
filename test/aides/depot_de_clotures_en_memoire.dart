import "package:go_mystock/fonctionnalites/cloture/domaine/depots/depot_de_clotures.dart";
import "package:go_mystock/fonctionnalites/cloture/domaine/entites/cloture_de_caisse.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";

class DepotDeCloturesEnMemoire implements DepotDeClotures {
  final List<ClotureDeCaisse> clotures = [];

  @override
  Future<void> enregistrer(ClotureDeCaisse cloture) async {
    clotures.add(cloture);
  }

  @override
  Future<List<ClotureDeCaisse>> listerEntre({
    required String boutiqueId,
    required DateCalendaire premierJour,
    required DateCalendaire dernierJour,
  }) async {
    final retenues = clotures.where((cloture) {
      return !cloture.jour.estAvant(premierJour) && !cloture.jour.estApres(dernierJour);
    }).toList();
    // meme ordre que la base : jour, puis heure, du plus recent au plus ancien
    retenues.sort((premiere, seconde) {
      final parJour = seconde.jour.compareTo(premiere.jour);
      if (parJour != 0) {
        return parJour;
      }
      return seconde.creeLe.compareTo(premiere.creeLe);
    });
    return retenues;
  }

  @override
  Future<ClotureDeCaisse?> dernierePourLeJour({
    required String boutiqueId,
    required DateCalendaire jour,
  }) async {
    final duJour = clotures.where((cloture) => cloture.jour == jour).toList().reversed.toList();
    if (duJour.isEmpty) {
      return null;
    }
    duJour.sort((premiere, seconde) => seconde.creeLe.compareTo(premiere.creeLe));
    return duJour.first;
  }
}
