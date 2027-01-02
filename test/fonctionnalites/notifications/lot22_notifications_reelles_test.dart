import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/notifications/domaine/services/resume_de_notifications.dart";
import "package:go_mystock/noyau/securite/role.dart";

void main() {
  test("aggravation d'un lot (J-30 -> J-7 -> expire) change la signature", () {
    final j30 = ResumeDeNotifications.genererCiblees(
      role: Role.gerant,
      lotsExpirant: const ["Lait (L-1) [jours30]"],
      produitsStockBas: const [],
      inventairesAFaire: const [],
    );
    final j7 = ResumeDeNotifications.genererCiblees(
      role: Role.gerant,
      lotsExpirant: const ["Lait (L-1) [jours7]"],
      produitsStockBas: const [],
      inventairesAFaire: const [],
    );
    final expire = ResumeDeNotifications.genererCiblees(
      role: Role.gerant,
      lotsExpirant: const ["Lait (L-1) [expire]"],
      produitsStockBas: const [],
      inventairesAFaire: const [],
    );

    expect(j30.single.signature, isNot(j7.single.signature));
    expect(j7.single.signature, isNot(expire.single.signature));
    expect(j30.single.cible, CibleNotification.alertes);
  });
}
