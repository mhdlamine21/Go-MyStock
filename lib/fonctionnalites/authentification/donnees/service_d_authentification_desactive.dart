import "package:go_mystock/fonctionnalites/authentification/domaine/depots/service_d_authentification_cloud.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/entites/erreurs_d_authentification.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/types/resultat.dart";

// utilise quand firebase est desactive : l'appli fonctionne alors entierement hors ligne
class ServiceDAuthentificationDesactive implements ServiceDAuthentificationCloud {
  const ServiceDAuthentificationDesactive();

  @override
  Future<CompteCloud?> compteActuel() async {
    return null;
  }

  @override
  Future<Resultat<CompteCloud>> inscrireGerant({
    required String email,
    required String motDePasse,
    required String boutiqueId,
    required String nomDeBoutique,
    required String nomDuGerant,
  }) async {
    return const Echec<CompteCloud>(AuthentificationCloudDesactivee());
  }

  @override
  Future<Resultat<ResultatPreparationEmail>> preparerInscriptionEmail({
    required String email,
    required String motDePasse,
  }) async {
    return const Echec<ResultatPreparationEmail>(AuthentificationCloudDesactivee());
  }

  @override
  Future<Resultat<bool>> verifierEmailActuel() async {
    return const Echec<bool>(AuthentificationCloudDesactivee());
  }

  @override
  Future<Resultat<void>> renvoyerEmailDeVerification() async {
    return const Echec<void>(AuthentificationCloudDesactivee());
  }

  @override
  Future<Resultat<CompteCloud>> connecterParEmail({
    required String email,
    required String motDePasse,
  }) async {
    return const Echec<CompteCloud>(AuthentificationCloudDesactivee());
  }

  @override
  Future<Resultat<ResultatConnexionGoogle>> connecterParGoogle() async {
    return const Echec<ResultatConnexionGoogle>(AuthentificationCloudDesactivee());
  }

  @override
  Future<Resultat<CompteCloud>> finaliserInscriptionGoogle({
    required String uid,
    required String email,
    required String boutiqueId,
    required String nomDeBoutique,
    required String nomDuGerant,
  }) async {
    return const Echec<CompteCloud>(AuthentificationCloudDesactivee());
  }

  @override
  Future<Resultat<CompteCloud>> creerCompteMembre({
    required String email,
    required String motDePasse,
    required String boutiqueId,
    required String nom,
    required Role role,
  }) async {
    return const Echec<CompteCloud>(AuthentificationCloudDesactivee());
  }

  @override
  Future<void> deconnecter() async {}
}
