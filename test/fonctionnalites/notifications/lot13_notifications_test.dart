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

  test("genere une notification par domaine avec payload et signature stable", () {
    final cibles = ResumeDeNotifications.genererCiblees(
      role: Role.gerant,
      lotsExpirant: const ["Lait (L-1)"],
      produitsStockBas: const ["Sucre"],
      inventairesAFaire: const ["Rayon frais"],
      dettesEnRetard: const ["Amadou"],
      dettesProches: const [],
    );
    expect(cibles.length, 3);
    expect(cibles.map((c) => c.cible).toList(), [
      CibleNotification.alertes,
      CibleNotification.credit,
      CibleNotification.inventaires,
    ]);
    expect(ResumeDeNotifications.analyserCible("credit"), CibleNotification.credit);
    expect(ResumeDeNotifications.analyserCible("inconnu"), isNull);

    final encodee = ResumeDeNotifications.encoderSignaturesVues(
      aujourdhuiIso: "2027-01-02",
      signatures: {cibles.first.signature},
    );
    expect(
      ResumeDeNotifications.lireSignaturesVues(encodee).contains(cibles.first.signature),
      isTrue,
    );
    expect(
      ResumeDeNotifications.doitEnvoyerAujourdhui(
        dernierJour: encodee,
        aujourdhuiIso: "2027-01-02",
      ),
      isFalse,
    );

    // meme liste = meme signature (pas de renvoi apres lecture)
    final repete = ResumeDeNotifications.genererCiblees(
      role: Role.gerant,
      lotsExpirant: const ["Lait (L-1)"],
      produitsStockBas: const ["Sucre"],
      inventairesAFaire: const [],
    );
    expect(repete.first.signature, cibles.first.signature);

    // nouvel article = signature differente (notifie a nouveau)
    final modifie = ResumeDeNotifications.genererCiblees(
      role: Role.gerant,
      lotsExpirant: const ["Lait (L-1)", "Yaourt (L-2)"],
      produitsStockBas: const ["Sucre"],
      inventairesAFaire: const [],
    );
    expect(modifie.first.signature, isNot(cibles.first.signature));
  });
}
