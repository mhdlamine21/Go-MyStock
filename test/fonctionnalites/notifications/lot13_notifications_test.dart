import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/notifications/domaine/services/resume_de_notifications.dart";
import "package:go_mystock/noyau/securite/role.dart";

void main() {
  test("le gerant et le magasinier recoivent le resume groupe", () {
    final resumeGerant = ResumeDeNotifications.generer(
      role: Role.gerant,
      lotsExpirant: const ["Lait L-1", "Yaourt L-2"],
      produitsStockBas: const ["Riz"],
      inventairesAFaire: const ["Contrôle du matin"],
    );
    expect(resumeGerant!.corps, contains("2 lot(s)"));
    expect(resumeGerant.corps, contains("1 produit(s)"));
    expect(resumeGerant.corps, contains("1 inventaire(s)"));

    final resumeMagasinier = ResumeDeNotifications.generer(
      role: Role.magasinier,
      lotsExpirant: const ["Lait L-1"],
      produitsStockBas: const [],
      inventairesAFaire: const [],
    );
    expect(resumeMagasinier, isNotNull);
  });

  test("le vendeur ne recoit que son inventaire", () {
    final sansInventaire = ResumeDeNotifications.generer(
      role: Role.vendeur,
      lotsExpirant: const ["Lait L-1"],
      produitsStockBas: const ["Riz"],
      inventairesAFaire: const [],
    );
    expect(sansInventaire, isNull);

    final avecInventaire = ResumeDeNotifications.generer(
      role: Role.vendeur,
      lotsExpirant: const ["Lait L-1"],
      produitsStockBas: const ["Riz"],
      inventairesAFaire: const ["Inventaire rayon"],
    );
    expect(avecInventaire!.corps, "1 inventaire(s) à faire");
  });

  test("au plus un resume par jour", () {
    expect(
      ResumeDeNotifications.doitEnvoyerAujourdhui(
        dernierJour: "2027-01-02",
        aujourdhuiIso: "2027-01-02",
      ),
      isFalse,
    );
    expect(
      ResumeDeNotifications.doitEnvoyerAujourdhui(
        dernierJour: "2027-01-01",
        aujourdhuiIso: "2027-01-02",
      ),
      isTrue,
    );
  });
}
