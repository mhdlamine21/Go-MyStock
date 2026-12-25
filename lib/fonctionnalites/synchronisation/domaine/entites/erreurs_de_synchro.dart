import "package:go_mystock/noyau/types/erreur_metier.dart";

final class OperationIntrouvable extends ErreurMetier {
  const OperationIntrouvable() : super("operation_introuvable", "cette operation n'existe pas");
}

// seule une operation bloquee peut etre relancee ou ecartee
final class OperationNonBloquee extends ErreurMetier {
  const OperationNonBloquee() : super("operation_non_bloquee", "cette operation n'est pas bloquee");
}

final class MotifDEcartementRequis extends ErreurMetier {
  const MotifDEcartementRequis()
    : super("motif_requis", "le motif d'ecartement est obligatoire");
}
