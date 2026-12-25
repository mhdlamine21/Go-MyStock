import "package:go_mystock/fonctionnalites/cloture/domaine/entites/cloture_de_caisse.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";

abstract interface class DepotDeClotures {
  Future<void> enregistrer(ClotureDeCaisse cloture);

  // toutes les clotures entre deux jours inclus, les plus recentes d'abord
  Future<List<ClotureDeCaisse>> listerEntre({
    required String boutiqueId,
    required DateCalendaire premierJour,
    required DateCalendaire dernierJour,
  });

  // la cloture la plus recente du jour, null si la caisse n'a pas ete cloturee
  Future<ClotureDeCaisse?> dernierePourLeJour({
    required String boutiqueId,
    required DateCalendaire jour,
  });
}
