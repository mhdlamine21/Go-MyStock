import "package:go_mystock/fonctionnalites/authentification/domaine/entites/credentiel.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/utilisateur.dart";

abstract interface class DepotDeConfiguration {
  // identifiant de la boutique de cet appareil, null avant la premiere configuration
  Future<String?> boutiqueLocale();

  Future<String?> emplacementPrincipal(String boutiqueId);

  // ecrit boutique, emplacement, gerant et credentiel en une seule transaction :
  // une coupure ne laisse jamais un gerant sans code
  Future<void> initialiser({
    required String boutiqueId,
    required String nomDeBoutique,
    required String emplacementId,
    required String nomDEmplacement,
    required Utilisateur gerant,
    required Credentiel credentiel,
    required DateTime creeLe,
  });
}
