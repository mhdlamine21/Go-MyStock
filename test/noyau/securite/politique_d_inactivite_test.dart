import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/noyau/securite/politique_d_inactivite.dart";

void main() {
  const politique = PolitiqueDInactivite(delai: Duration(minutes: 5));
  final debut = DateTime.utc(2026, 10, 22, 8);

  test("avant le delai, la session reste ouverte", () {
    final maintenant = debut.add(const Duration(minutes: 4, seconds: 59));
    expect(politique.estExpiree(derniereActivite: debut, maintenant: maintenant), isFalse);
  });

  test("au delai exact, la session expire", () {
    final maintenant = debut.add(const Duration(minutes: 5));
    expect(politique.estExpiree(derniereActivite: debut, maintenant: maintenant), isTrue);
  });

  test("temps restant decroit puis reste a zero", () {
    expect(
      politique.tempsRestant(
        derniereActivite: debut,
        maintenant: debut.add(const Duration(minutes: 2)),
      ),
      const Duration(minutes: 3),
    );
    expect(
      politique.tempsRestant(
        derniereActivite: debut,
        maintenant: debut.add(const Duration(minutes: 9)),
      ),
      Duration.zero,
    );
  });

  test("le delai par defaut est de cinq minutes", () {
    expect(const PolitiqueDInactivite().delai, const Duration(minutes: 5));
  });
}
