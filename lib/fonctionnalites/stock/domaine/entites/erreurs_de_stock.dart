import "package:go_mystock/noyau/types/erreur_metier.dart";

final class LotInconnu extends ErreurMetier {
  const LotInconnu(String message) : super("lot_inconnu", message);
}

final class StockInsuffisant extends ErreurMetier {
  const StockInsuffisant(String message) : super("stock_insuffisant", message);
}
