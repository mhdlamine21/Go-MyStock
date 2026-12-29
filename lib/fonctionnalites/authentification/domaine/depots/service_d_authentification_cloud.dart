import "package:meta/meta.dart";

import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/types/resultat.dart";

@immutable
final class CompteCloud {
  const CompteCloud({
    required this.uid,
    required this.email,
    required this.boutiqueId,
    required this.nom,
    required this.role,
    required this.estActif,
  });

  final String uid;
  final String email;
  final String boutiqueId;
  final String nom;
  final Role role;
  final bool estActif;
}

sealed class ResultatConnexionGoogle {
  const ResultatConnexionGoogle();
}

final class ConnexionGoogleReussie extends ResultatConnexionGoogle {
  const ConnexionGoogleReussie(this.compte);

  final CompteCloud compte;
}

final class PremierAccesGoogle extends ResultatConnexionGoogle {
  const PremierAccesGoogle({
    required this.uid,
    required this.email,
    required this.nomAffiche,
  });

  final String uid;
  final String email;
  final String nomAffiche;
}

final class ConnexionGoogleAnnulee extends ResultatConnexionGoogle {
  const ConnexionGoogleAnnulee();
}

// contrat pur (sans firebase) pour l'authentification cloud et la gestion des comptes
abstract interface class ServiceDAuthentificationCloud {
  Future<CompteCloud?> compteActuel();

  Future<Resultat<CompteCloud>> inscrireGerant({
    required String email,
    required String motDePasse,
    required String boutiqueId,
    required String nomDeBoutique,
    required String nomDuGerant,
  });

  Future<Resultat<CompteCloud>> connecterParEmail({
    required String email,
    required String motDePasse,
  });

  Future<Resultat<ResultatConnexionGoogle>> connecterParGoogle();

  Future<Resultat<CompteCloud>> finaliserInscriptionGoogle({
    required String uid,
    required String email,
    required String boutiqueId,
    required String nomDeBoutique,
    required String nomDuGerant,
  });

  // utilise une seconde instance FirebaseApp pour ne jamais deconnecter le gerant
  Future<Resultat<CompteCloud>> creerCompteMembre({
    required String email,
    required String motDePasse,
    required String boutiqueId,
    required String nom,
    required Role role,
  });

  Future<void> deconnecter();
}
