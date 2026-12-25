import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/lot_de_catalogue.dart";

abstract interface class DepotDuCatalogueRecu {
  Future<String?> curseur(String boutiqueId);

  // fusionne la page puis garde le curseur, en une seule transaction
  // un document local plus recent ou egal n'est jamais ecrase
  Future<ResultatDApplication> appliquer({
    required String boutiqueId,
    required LotDeCatalogue lot,
  });
}

final class ResultatDApplication {
  const ResultatDApplication({
    required this.produitsAppliques,
    required this.declinaisonsAppliquees,
    required this.nombreDeCodesEnDouble,
  });

  final int produitsAppliques;
  final int declinaisonsAppliquees;
  final int nombreDeCodesEnDouble;
}
