import "package:go_mystock/fonctionnalites/tableau_de_bord/domaine/entites/situation_de_boutique.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";

abstract interface class DepotDeSituation {
  // produits actifs, stock par lot, couts et ventes validees du jour
  Future<SituationDeBoutique> lire({required String boutiqueId, required DateCalendaire jour});
}
