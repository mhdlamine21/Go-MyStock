import "package:cloud_functions/cloud_functions.dart";

import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/passerelle_d_identite.dart";
import "package:go_mystock/noyau/securite/role.dart";

class PasserelleDIdentiteFirebase implements PasserelleDIdentite {
  PasserelleDIdentiteFirebase(this._fonctions);

  final FirebaseFunctions _fonctions;

  @override
  Future<void> ouvrirLaBoutique({
    required String boutiqueId,
    required String emplacementId,
    required String nomDeBoutique,
    required String nomAppareil,
    required String utilisateurId,
    required String nomUtilisateur,
  }) async {
    await _appeler("ouvrirLaBoutique", {
      "boutiqueId": boutiqueId,
      "emplacementId": emplacementId,
      "nomDeBoutique": nomDeBoutique,
      "nomAppareil": nomAppareil,
      "utilisateurId": utilisateurId,
      "nomUtilisateur": nomUtilisateur,
    });
  }

  @override
  Future<CodeDEnrolement> creerUnCode(Role role) async {
    final donnees = await _appeler("creerUnCodeDEnrolement", {"role": role.name});
    final code = donnees["code"];
    final expireLe = donnees["expireLe"];
    if (code is! String || expireLe is! String) {
      throw const RefusDIdentite(code: "internal", message: "reponse du serveur inattendue");
    }
    return CodeDEnrolement(code: code, expireLe: DateTime.parse(expireLe));
  }

  @override
  Future<AppareilRejoint> rejoindre({
    required String code,
    required String nomAppareil,
    required String utilisateurId,
    required String nomUtilisateur,
  }) async {
    final donnees = await _appeler("rejoindreLaBoutique", {
      "code": code,
      "nomAppareil": nomAppareil,
      "utilisateurId": utilisateurId,
      "nomUtilisateur": nomUtilisateur,
    });
    final role = _lireLeRole(donnees["role"]);
    final boutiqueId = donnees["boutiqueId"];
    final emplacementId = donnees["emplacementId"];
    final nomDeBoutique = donnees["nomDeBoutique"];
    if (role == null || boutiqueId is! String || emplacementId is! String) {
      throw const RefusDIdentite(code: "internal", message: "reponse du serveur inattendue");
    }
    return AppareilRejoint(
      role: role,
      boutiqueId: boutiqueId,
      emplacementId: emplacementId,
      nomDeBoutique: nomDeBoutique as String? ?? "",
    );
  }

  @override
  Future<List<AppareilDeLaBoutique>> lister() async {
    final donnees = await _appeler("listerLesAppareils", const {});
    final brut = donnees["appareils"];
    if (brut is! List<Object?>) {
      throw const RefusDIdentite(code: "internal", message: "reponse du serveur inattendue");
    }
    final appareils = <AppareilDeLaBoutique>[];
    for (final element in brut) {
      if (element is! Map<Object?, Object?>) {
        continue;
      }
      final role = _lireLeRole(element["role"]);
      final id = element["uid"];
      if (role == null || id is! String) {
        continue;
      }
      appareils.add(
        AppareilDeLaBoutique(
          id: id,
          nom: element["nomAppareil"] as String? ?? "Appareil",
          role: role,
          estRevoque: element["estAppareilRevoque"] == true,
          creeLe: DateTime.tryParse(element["creeLe"] as String? ?? ""),
        ),
      );
    }
    return appareils;
  }

  Role? _lireLeRole(Object? valeur) {
    for (final role in Role.values) {
      if (role.name == valeur) {
        return role;
      }
    }
    return null;
  }

  @override
  Future<void> revoquer(String appareilId) async {
    await _appeler("revoquerUnAppareil", {"uidAppareil": appareilId});
  }

  Future<Map<Object?, Object?>> _appeler(String nom, Map<String, Object?> donnees) async {
    try {
      final reponse = await _fonctions.httpsCallable(nom).call<Map<Object?, Object?>>(donnees);
      return reponse.data;
    } on FirebaseFunctionsException catch (erreur) {
      throw RefusDIdentite(code: erreur.code, message: erreur.message ?? erreur.code);
    }
  }
}
