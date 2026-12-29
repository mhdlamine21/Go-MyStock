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

final class EmailInvalide extends ErreurMetier {
  const EmailInvalide() : super("email_invalide", "adresse e-mail invalide");
}

final class MotDePasseTropFaible extends ErreurMetier {
  const MotDePasseTropFaible()
    : super("mot_de_passe_trop_faible", "mot de passe trop court (6 caracteres minimum)");
}

final class EmailDejaUtilise extends ErreurMetier {
  const EmailDejaUtilise()
    : super("email_deja_utilise", "cette adresse e-mail est deja utilisee");
}

final class IdentifiantsCloudIncorrects extends ErreurMetier {
  const IdentifiantsCloudIncorrects()
    : super("identifiants_cloud_incorrects", "e-mail ou mot de passe incorrect");
}

final class CompteCloudDesactive extends ErreurMetier {
  const CompteCloudDesactive()
    : super("compte_cloud_desactive", "ce compte en ligne est desactive");
}

final class CompteCloudIntrouvable extends ErreurMetier {
  const CompteCloudIntrouvable()
    : super("compte_cloud_introuvable", "aucune boutique rattachee a ce compte");
}

final class ReseauAuthIndisponible extends ErreurMetier {
  const ReseauAuthIndisponible()
    : super("reseau_auth_indisponible", "connexion internet indisponible");
}

final class TropDeTentativesCloud extends ErreurMetier {
  const TropDeTentativesCloud()
    : super("trop_de_tentatives_cloud", "trop de tentatives, reessayez plus tard");
}

final class AuthentificationCloudDesactivee extends ErreurMetier {
  const AuthentificationCloudDesactivee()
    : super("auth_cloud_desactivee", "la connexion en ligne n'est pas configuree");
}

final class ErreurAuthentificationCloud extends ErreurMetier {
  const ErreurAuthentificationCloud(String message)
    : super("erreur_auth_cloud", message);
}
