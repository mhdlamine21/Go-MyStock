import "package:go_mystock/noyau/types/erreur_metier.dart";

// reseau coupe ou serveur occupe : rien n'est perdu, on reessaiera
final class ServeurInjoignable extends ErreurMetier {
  const ServeurInjoignable(String message) : super("serveur_injoignable", message);
}

// la connexion du compte a expire : il faut se reconnecter
final class ConnexionExpiree extends ErreurMetier {
  const ConnexionExpiree() : super("session_expiree", "la connexion a expire");
}

// le serveur refuse pour de bon : droit retire, appareil revoque
final class TelechargementRefuse extends ErreurMetier {
  const TelechargementRefuse(String message) : super("telechargement_refuse", message);
}

// le serveur a rendu quelque chose d'inattendu : on n'applique rien
final class ReponseDeCatalogueInvalide extends ErreurMetier {
  const ReponseDeCatalogueInvalide()
    : super("reponse_invalide", "la reponse du serveur est illisible");
}

// le serveur redonne la meme page sans avancer : on s'arrete plutot que de boucler
final class TelechargementSansFin extends ErreurMetier {
  const TelechargementSansFin()
    : super("telechargement_sans_fin", "le catalogue est trop long a telecharger");
}
