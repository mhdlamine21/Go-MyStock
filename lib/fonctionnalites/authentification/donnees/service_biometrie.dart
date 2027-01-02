import "package:drift/drift.dart";
import "package:flutter/foundation.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:local_auth/local_auth.dart";

import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/securite/garde_verrouillage.dart";

// empreinte ou visage par utilisateur : propre a cet appareil, le code secret reste le secours
abstract interface class CapteurBiometrique {
  Future<bool> estDisponible();
  Future<bool> authentifier();
}

class CapteurBiometriqueLocal implements CapteurBiometrique {
  CapteurBiometriqueLocal([LocalAuthentication? auth]) : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<bool> estDisponible() async {
    if (kIsWeb) {
      return false;
    }
    try {
      final supporte = await _auth.isDeviceSupported();
      final peutVerifier = await _auth.canCheckBiometrics;
      return supporte && peutVerifier;
    } on Object {
      return false;
    }
  }

  @override
  Future<bool> authentifier() async {
    try {
      return await GardeVerrouillage.executer(
        () => _auth.authenticate(
          localizedReason: "Déverrouiller Go MyStock avec votre empreinte ou votre visage",
          biometricOnly: true,
        ),
      );
    } on Object {
      return false;
    }
  }
}

class ServiceBiometrie {
  ServiceBiometrie(this._base, this._capteur);

  final BaseLocale _base;
  final CapteurBiometrique _capteur;

  Future<bool> estDisponible() => _capteur.estDisponible();

  Future<bool> estActiveePour(String utilisateurId) async {
    final ligne = await (_base.select(_base.longueursDePin)
          ..where((table) => table.utilisateurId.equals(utilisateurId)))
        .getSingleOrNull();
    return ligne?.biometrieActivee ?? false;
  }

  Future<void> definirPour(String utilisateurId, bool active) async {
    final ligne = await (_base.select(_base.longueursDePin)
          ..where((table) => table.utilisateurId.equals(utilisateurId)))
        .getSingleOrNull();
    if (ligne != null) {
      await (_base.update(_base.longueursDePin)
            ..where((table) => table.utilisateurId.equals(utilisateurId)))
          .write(LongueursDePinCompanion(biometrieActivee: Value(active)));
      return;
    }
    final credentiel = await (_base.select(_base.credentielsLocaux)
          ..where((table) => table.utilisateurId.equals(utilisateurId)))
        .getSingleOrNull();
    if (credentiel == null) {
      return;
    }
    await _base.into(_base.longueursDePin).insertOnConflictUpdate(
          LongueursDePinCompanion.insert(
            utilisateurId: utilisateurId,
            sel: credentiel.sel,
            longueur: 4,
            biometrieActivee: Value(active),
          ),
        );
  }

  Future<bool> verifierPour(String utilisateurId) async {
    final active = await estActiveePour(utilisateurId);
    if (!active) {
      return false;
    }
    final disponible = await estDisponible();
    if (!disponible) {
      return false;
    }
    return _capteur.authentifier();
  }
}

final fournisseurServiceBiometrie = Provider<ServiceBiometrie>((ref) {
  return ServiceBiometrie(ref.watch(fournisseurBaseLocale), CapteurBiometriqueLocal());
});
