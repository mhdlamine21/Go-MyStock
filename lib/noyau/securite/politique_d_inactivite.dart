import "package:go_mystock/noyau/constantes.dart";

// une caisse laissee ouverte dans une boutique est une porte ouverte : passe ce delai sans
// aucun toucher, la session se ferme et le code est redemande
class PolitiqueDInactivite {
  const PolitiqueDInactivite({this.delai = DELAI_INACTIVITE_PAR_DEFAUT});

  final Duration delai;

  bool estExpiree({required DateTime derniereActivite, required DateTime maintenant}) {
    return maintenant.difference(derniereActivite) >= delai;
  }

  Duration tempsRestant({required DateTime derniereActivite, required DateTime maintenant}) {
    final reste = delai - maintenant.difference(derniereActivite);
    if (reste.isNegative) {
      return Duration.zero;
    }
    return reste;
  }
}
