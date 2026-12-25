import "package:go_mystock/noyau/types/erreur_metier.dart";

final class ReceptionInvalide extends ErreurMetier {
  const ReceptionInvalide(String message) : super("reception_invalide", message);
}

// on ne range pas en rayon un produit deja perime
final class LotDejaExpire extends ErreurMetier {
  const LotDejaExpire(String message) : super("lot_deja_expire", message);
}
