import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/rapports/donnees/service_demo_et_courbes.dart";
import "package:go_mystock/noyau/securite/role.dart";

import "../../aide_base_en_memoire.dart";

void main() {
  test("boutique demo separee, courbes par role, suppression propre", () async {
    final base = creerBaseEnMemoire();
    addTearDown(base.close);
    await preparerCatalogue(base);

    final demo = ServiceDeDemonstration(base);
    expect(await demo.existe(), isFalse);

    await demo.creer(DateTime.utc(2027, 1, 2, 10));
    expect(await demo.existe(), isTrue);

    final lecteur = LecteurDeCourbes(base);
    final gerant = await lecteur.lire(boutiqueId: BOUTIQUE_DEMO_ID, role: Role.gerant);
    expect(gerant.ventesParJour, isNotEmpty);
    expect(gerant.prixAchatVente, isNotEmpty);
    expect(gerant.pertesParMotif, isNotEmpty);
    expect(gerant.ventesParVendeur.length, 2);

    // vendeur ne voit jamais les prix d'achat
    final vendeur = await lecteur.lire(boutiqueId: BOUTIQUE_DEMO_ID, role: Role.vendeur);
    expect(vendeur.prixAchatVente, isEmpty);

    await demo.effacer();
    expect(await demo.existe(), isFalse);

    // la boutique reelle n'a jamais ete touchee
    final reelles = await (base.select(base.boutiques)
          ..where((t) => t.id.equals(BOUTIQUE_TEST)))
        .get();
    expect(reelles.length, 1);
  });
}
