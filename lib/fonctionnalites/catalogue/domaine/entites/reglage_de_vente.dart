import "package:go_mystock/noyau/types/unite_de_saisie.dart";

class ReglageDeVente {
  const ReglageDeVente({
    required this.unites,
    required this.unitePrix,
    this.aDateExpiration = false,
  });

  factory ReglageDeVente.depuisTexte(
    String unites,
    String unitePrix, {
    bool aDateExpiration = false,
  }) {
    return ReglageDeVente(
      unites: unites.split(",").map(UniteDeSaisie.values.byName).toList(),
      unitePrix: UniteDeSaisie.values.byName(unitePrix),
      aDateExpiration: aDateExpiration,
    );
  }

  final List<UniteDeSaisie> unites;
  final UniteDeSaisie unitePrix;
  final bool aDateExpiration;

  String get unitesEnTexte => unites.map((unite) => unite.name).join(",");
}
