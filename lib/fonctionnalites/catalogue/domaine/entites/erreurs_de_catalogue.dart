import "package:go_mystock/noyau/types/erreur_metier.dart";

final class ProduitInvalide extends ErreurMetier {
  const ProduitInvalide(String message) : super("produit_invalide", message);
}

final class CodeBarresDejaUtilise extends ErreurMetier {
  const CodeBarresDejaUtilise(String message) : super("code_barres_deja_utilise", message);
}

final class ProduitInconnu extends ErreurMetier {
  const ProduitInconnu() : super("produit_inconnu", "ce produit n'existe pas");
}

// archiver un produit qui a du stock le ferait disparaitre des alertes et des valeurs
final class ProduitEncoreEnStock extends ErreurMetier {
  const ProduitEncoreEnStock(String message) : super("produit_en_stock", message);
}
