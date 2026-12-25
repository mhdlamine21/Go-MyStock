import "package:meta/meta.dart";

// ce que le serveur repond a une operation : le moteur agit differemment selon le cas
@immutable
sealed class ReponseDuServeur {
  const ReponseDuServeur();
}

// recue et appliquee, ou deja recue plus tot : dans les deux cas l'operation est terminee
final class OperationAcceptee extends ReponseDuServeur {
  const OperationAcceptee({this.estDejaRecue = false});

  final bool estDejaRecue;
}

// regle metier ou droit refuse : reessayer donnerait la meme reponse, le gerant doit decider
final class OperationRefusee extends ReponseDuServeur {
  const OperationRefusee({required this.code, required this.message});

  final String code;
  final String message;
}

// reseau coupe, serveur occupe : on reessaiera plus tard avec les delais habituels
final class ServeurIndisponible extends ReponseDuServeur {
  const ServeurIndisponible(this.message);

  final String message;
}

// la connexion du compte a expire : on arrete sans compter d'echec, il faut se reconnecter
final class SessionExpiree extends ReponseDuServeur {
  const SessionExpiree();
}
