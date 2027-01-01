import "package:go_mystock/fonctionnalites/catalogue/presentation/formatage_de_stock.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/ligne_de_panier.dart";

abstract final class FormatageDeCaisse {
  static String quantite(LigneDePanier ligne) {
    return FormatageDeStock.quantite(ligne.quantite, ligne.uniteDeBase);
  }
}
