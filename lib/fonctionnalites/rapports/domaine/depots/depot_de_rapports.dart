import "package:go_mystock/fonctionnalites/rapports/domaine/entites/declaration_de_perte.dart";
import "package:go_mystock/fonctionnalites/rapports/domaine/entites/sortie_perdue.dart";

abstract interface class DepotDeRapports {
  // pertes, casses et dons ecrits entre debut (inclus) et fin (exclu)
  Future<List<SortiePerdue>> sortiesPerdues({
    required String boutiqueId,
    required DateTime debut,
    required DateTime fin,
  });

  // declarations les plus recentes d'abord, un lot par ligne regroupe par operation
  Future<List<DeclarationDePerte>> declarationsDePertes({
    required String boutiqueId,
    required DateTime debut,
    required DateTime fin,
  });
}
