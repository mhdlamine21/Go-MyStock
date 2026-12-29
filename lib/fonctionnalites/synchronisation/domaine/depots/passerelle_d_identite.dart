import "package:go_mystock/noyau/securite/role.dart";

class CodeDEnrolement {
  const CodeDEnrolement({required this.code, required this.expireLe});

  final String code;
  final DateTime expireLe;
}

// ce que le telephone invite doit reproduire localement pour partager le stock du gerant
class AppareilRejoint {
  const AppareilRejoint({
    required this.role,
    required this.boutiqueId,
    required this.emplacementId,
    required this.nomDeBoutique,
  });

  final Role role;
  final String boutiqueId;
  final String emplacementId;
  final String nomDeBoutique;
}

class AppareilDeLaBoutique {
  const AppareilDeLaBoutique({
    required this.id,
    required this.nom,
    required this.role,
    required this.estRevoque,
    required this.creeLe,
  });

  final String id;
  final String nom;
  final Role role;
  final bool estRevoque;
  final DateTime? creeLe;
}

// le serveur a dit non : code expire, boutique deja prise, droits insuffisants...
class RefusDIdentite implements Exception {
  const RefusDIdentite({required this.code, required this.message});

  // code firebase : already-exists, permission-denied, not-found, invalid-argument, unavailable
  final String code;
  final String message;

  @override
  String toString() => "RefusDIdentite($code): $message";
}

abstract interface class PasserelleDIdentite {
  Future<void> ouvrirLaBoutique({
    required String boutiqueId,
    required String emplacementId,
    required String nomDeBoutique,
    required String nomAppareil,
    required String utilisateurId,
    required String nomUtilisateur,
  });

  Future<CodeDEnrolement> creerUnCode(Role role);

  // l'utilisateur local est enregistre par le serveur avec le role du code, sans code secret
  Future<AppareilRejoint> rejoindre({
    required String code,
    required String nomAppareil,
    required String utilisateurId,
    required String nomUtilisateur,
  });

  Future<List<AppareilDeLaBoutique>> lister();

  Future<void> revoquer(String appareilId);
}
