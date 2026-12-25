import "package:go_mystock/noyau/types/erreur_metier.dart";

final class PinInvalide extends ErreurMetier {
  const PinInvalide(String message) : super("pin_invalide", message);
}

final class PinTropFaible extends ErreurMetier {
  const PinTropFaible(String message) : super("pin_trop_faible", message);
}

final class PinIncorrect extends ErreurMetier {
  const PinIncorrect({required this.essaisRestants})
    : super("pin_incorrect", "code incorrect");

  final int essaisRestants;
}

final class CompteVerrouille extends ErreurMetier {
  const CompteVerrouille({required this.deverrouilleLe})
    : super("compte_verrouille", "trop d'essais, reessayez plus tard");

  final DateTime deverrouilleLe;
}

final class UtilisateurIntrouvable extends ErreurMetier {
  const UtilisateurIntrouvable() : super("utilisateur_introuvable", "utilisateur introuvable");
}

final class UtilisateurInactif extends ErreurMetier {
  const UtilisateurInactif() : super("utilisateur_inactif", "ce compte est desactive");
}

final class CredentielAbsent extends ErreurMetier {
  const CredentielAbsent() : super("credentiel_absent", "aucun code n'est defini");
}

final class AncienPinRequis extends ErreurMetier {
  const AncienPinRequis() : super("ancien_pin_requis", "l'ancien code est requis");
}

final class ApprobationRefusee extends ErreurMetier {
  const ApprobationRefusee(String message) : super("approbation_refusee", message);
}
