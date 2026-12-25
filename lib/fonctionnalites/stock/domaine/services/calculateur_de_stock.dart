import "package:go_mystock/fonctionnalites/stock/domaine/entites/mouvement_de_stock.dart";
import "package:go_mystock/noyau/constantes.dart";
import "package:go_mystock/noyau/types/quantite.dart";

// le stock n'est jamais stocke : il est la somme des mouvements du journal
abstract final class CalculateurDeStock {
  static Quantite stockTotal(Iterable<MouvementDeStock> mouvements) {
    var total = Quantite.zero;
    for (final mouvement in _sansDoublons(mouvements)) {
      total = total + mouvement.variation;
    }
    return total;
  }

  // la cle IDENTIFIANT_SANS_LOT regroupe les mouvements qui n'ont pas de lot
  static Map<String, Quantite> stockParLot(Iterable<MouvementDeStock> mouvements) {
    final stocks = <String, Quantite>{};
    for (final mouvement in _sansDoublons(mouvements)) {
      final cle = mouvement.lotId ?? IDENTIFIANT_SANS_LOT;
      final stockActuel = stocks[cle] ?? Quantite.zero;
      stocks[cle] = stockActuel + mouvement.variation;
    }
    return stocks;
  }

  // un stock negatif est une anomalie visible du gerant, jamais un blocage de vente
  static List<String> lotsEnAnomalie(Map<String, Quantite> stocksParLot) {
    final lotsNegatifs = <String>[];
    for (final entree in stocksParLot.entries) {
      if (entree.value.estNegative) {
        lotsNegatifs.add(entree.key);
      }
    }
    lotsNegatifs.sort();
    return lotsNegatifs;
  }

  // le journal peut etre rejoue plusieurs fois par la synchro : on ignore les lignes deja vues
  static Iterable<MouvementDeStock> _sansDoublons(Iterable<MouvementDeStock> mouvements) {
    final identifiantsVus = <String>{};
    final uniques = <MouvementDeStock>[];
    for (final mouvement in mouvements) {
      if (identifiantsVus.add(mouvement.id)) {
        uniques.add(mouvement);
      }
    }
    return uniques;
  }
}
