import "package:go_mystock/fonctionnalites/configuration/domaine/entites/parametres_de_boutique.dart";

abstract interface class DepotDeParametres {
  // null si la boutique est inconnue
  Future<ParametresDeBoutique?> lire(String boutiqueId);

  // met a jour le nom de la boutique et ses reglages en une seule transaction
  Future<void> enregistrer({
    required String boutiqueId,
    required String nomDeBoutique,
    required int delaiDInactiviteEnMinutes,
    bool remplirPrixAutomatiquement = true,
    int plafondCreditParDefaut = 0,
    required DateTime modifieLe,
  });
}
