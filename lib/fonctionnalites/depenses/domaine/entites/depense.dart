import "package:meta/meta.dart";

import "package:go_mystock/noyau/types/erreur_metier.dart";
import "package:go_mystock/noyau/types/montant.dart";

enum CategorieDepense {
  loyer,
  electricite,
  transport,
  salaire,
  maintenance,
  autre,
}

@immutable
final class Depense {
  const Depense({
    required this.id,
    required this.boutiqueId,
    required this.montant,
    required this.categorie,
    required this.date,
    this.description,
  });

  final String id;
  final String boutiqueId;
  final Montant montant;
  final CategorieDepense categorie;
  final DateTime date;
  final String? description;
}

final class DepenseInvalide extends ErreurMetier {
  const DepenseInvalide(String message) : super("depense_invalide", message);
}
