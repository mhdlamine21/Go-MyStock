import "dart:convert";
import "dart:io";

import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/noyau/securite/politique_de_permissions.dart";
import "package:go_mystock/noyau/securite/role.dart";

void main() {
  group("PolitiqueDePermissions", () {
    final contrat = jsonDecode(File("test/contrats/matrice_permissions.json").readAsStringSync())
        as Map<String, dynamic>;
    final roles = contrat["roles"] as Map<String, dynamic>;

    test("la matrice dart est identique au contrat json", () {
      expect(roles.keys.toSet(), Role.values.map((role) => role.name).toSet());
      for (final role in Role.values) {
        final attendues = (roles[role.name] as List<dynamic>).cast<String>().toSet();
        final reelles = PolitiqueDePermissions.MATRICE[role]!.map((p) => p.name).toSet();
        expect(reelles, attendues, reason: "role ${role.name}");
      }
    });

    test("toutes les permissions du contrat existent dans l'enum", () {
      final noms = Permission.values.map((permission) => permission.name).toSet();
      for (final liste in roles.values) {
        expect(noms.containsAll((liste as List<dynamic>).cast<String>()), isTrue);
      }
    });

    test("le vendeur ne voit ni prix d'achat ni marges", () {
      expect(PolitiqueDePermissions.autorise(Role.vendeur, Permission.voirPrixAchat), isFalse);
      expect(PolitiqueDePermissions.autorise(Role.vendeur, Permission.voirMarges), isFalse);
    });

    test("seul le gerant vend un lot expire ou annule une vente", () {
      for (final role in Role.values) {
        final estGerant = role == Role.gerant;
        expect(PolitiqueDePermissions.autorise(role, Permission.vendreLotExpire), estGerant);
        expect(PolitiqueDePermissions.autorise(role, Permission.annulerVente), estGerant);
        expect(PolitiqueDePermissions.autorise(role, Permission.accorderRemiseLibre), estGerant);
        expect(PolitiqueDePermissions.autorise(role, Permission.gererSynchronisation), estGerant);
        expect(PolitiqueDePermissions.autorise(role, Permission.consulterClotures), estGerant);
        expect(PolitiqueDePermissions.autorise(role, Permission.gererParametres), estGerant);
      }
    });
  });
}
