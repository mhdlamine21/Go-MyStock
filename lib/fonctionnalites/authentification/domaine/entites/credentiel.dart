import "package:meta/meta.dart";

// empreinte du pin, propre a cet appareil : elle n'est jamais synchronisee
@immutable
final class Credentiel {
  const Credentiel({
    required this.utilisateurId,
    required this.sel,
    required this.empreinte,
    required this.iterations,
    required this.echecsConsecutifs,
    this.verrouilleJusqua,
  });

  final String utilisateurId;

  // sel et empreinte en hexadecimal
  final String sel;
  final String empreinte;
  final int iterations;
  final int echecsConsecutifs;
  final DateTime? verrouilleJusqua;

  bool estVerrouille(DateTime maintenant) {
    final fin = verrouilleJusqua;
    if (fin == null) {
      return false;
    }
    return maintenant.isBefore(fin);
  }

  Credentiel avecEchec({required int echecs, DateTime? verrouilleJusqua}) {
    return Credentiel(
      utilisateurId: utilisateurId,
      sel: sel,
      empreinte: empreinte,
      iterations: iterations,
      echecsConsecutifs: echecs,
      verrouilleJusqua: verrouilleJusqua,
    );
  }

  Credentiel remisAZero() {
    return Credentiel(
      utilisateurId: utilisateurId,
      sel: sel,
      empreinte: empreinte,
      iterations: iterations,
      echecsConsecutifs: 0,
    );
  }
}
