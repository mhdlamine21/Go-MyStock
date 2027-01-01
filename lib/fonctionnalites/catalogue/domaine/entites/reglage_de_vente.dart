import "package:go_mystock/noyau/types/unite_de_saisie.dart";

class ReglageDeVente {
  const ReglageDeVente({required this.unites, required this.unitePrix});

  factory ReglageDeVente.depuisTexte(String unites, String unitePrix) {
    return ReglageDeVente(
      unites: unites.split(",").map(UniteDeSaisie.values.byName).toList(),
      unitePrix: UniteDeSaisie.values.byName(unitePrix),
    );
  }

  final List<UniteDeSaisie> unites;
  final UniteDeSaisie unitePrix;

  String get unitesEnTexte => unites.map((unite) => unite.name).join(",");
}
