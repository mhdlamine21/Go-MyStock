import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/authentification/domaine/entites/utilisateur.dart";
import "package:go_mystock/fonctionnalites/cloture/domaine/cas_d_usage/consulter_les_clotures.dart";
import "package:go_mystock/fonctionnalites/cloture/domaine/entites/cloture_de_caisse.dart";
import "package:go_mystock/fonctionnalites/cloture/domaine/entites/jour_de_cloture.dart";
import "package:go_mystock/fonctionnalites/rapports/domaine/entites/periode_de_rapport.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/erreurs_de_vente.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";
import "package:go_mystock/noyau/types/montant.dart";

import "../../aides/depot_de_clotures_en_memoire.dart";
import "../../aides/depots_authentification_en_memoire.dart";

ClotureDeCaisse cloture(
  String id,
  DateCalendaire jour,
  int attendues,
  int comptees, {
  int heure = 18,
  String utilisateurId = "awa",
}) {
  return ClotureDeCaisse(
    id: id,
    boutiqueId: "boutique-1",
    emplacementId: "emplacement-1",
    utilisateurId: utilisateurId,
    jour: jour,
    nombreDeVentes: 2,
    totalDesVentes: const Montant(10000),
    fondDeCaisse: Montant.zero,
    especesAttendues: Montant(attendues),
    especesComptees: Montant(comptees),
    creeLe: DateTime.utc(jour.annee, jour.mois, jour.jour, heure),
  );
}

void main() {
  late DepotDeCloturesEnMemoire clotures;
  late DepotDUtilisateursEnMemoire utilisateurs;
  late ConsulterLesClotures cas;
  final aujourdhui = DateCalendaire(2026, 10, 23);

  setUp(() {
    clotures = DepotDeCloturesEnMemoire();
    utilisateurs = DepotDUtilisateursEnMemoire();
    utilisateurs.utilisateurs["awa"] = const Utilisateur(
      id: "awa",
      boutiqueId: "boutique-1",
      nom: "Awa",
      role: Role.vendeur,
      estActif: true,
    );
    cas = ConsulterLesClotures(
      depotDeClotures: clotures,
      depotDUtilisateurs: utilisateurs,
      horloge: HorlogeFixe(DateTime.utc(2026, 10, 23, 20)),
    );
  });

  Future<HistoriqueDesClotures?> lire({
    Role role = Role.gerant,
    PeriodeDeRapport periode = PeriodeDeRapport.septJours,
  }) async {
    final resultat = await cas.executer(
      boutiqueId: "boutique-1",
      role: role,
      periode: periode,
    );
    return resultat.valeurOuNull;
  }

  group("ConsulterLesClotures", () {
    test("seul le gerant consulte l'historique", () async {
      for (final role in [Role.vendeur, Role.magasinier]) {
        final resultat = await cas.executer(
          boutiqueId: "boutique-1",
          role: role,
          periode: PeriodeDeRapport.septJours,
        );
        expect(resultat.erreurOuNull, isA<PermissionRefusee>());
      }
    });

    test("un jour par ligne, les plus recents d'abord, avec le nom de qui a cloture", () async {
      clotures.clotures.addAll([
        cloture("c1", DateCalendaire(2026, 10, 21), 8000, 8000),
        cloture("c2", DateCalendaire(2026, 10, 23), 9000, 8500),
      ]);
      final historique = (await lire())!;
      expect(historique.jours.map((jour) => jour.retenue.id), ["c2", "c1"]);
      expect(historique.jours.first.clotureParNom, "Awa");
    });

    test("une cloture refaite garde la plus recente et le nombre de clotures", () async {
      final jour = DateCalendaire(2026, 10, 23);
      clotures.clotures.addAll([
        cloture("c1", jour, 9000, 8000, heure: 17),
        cloture("c2", jour, 9000, 9000, heure: 19),
      ]);
      final historique = (await lire())!;
      expect(historique.jours, hasLength(1));
      expect(historique.jours.single.retenue.id, "c2");
      expect(historique.jours.single.nombreDeClotures, 2);
      expect(historique.jours.single.aEteRefaite, isTrue);
    });

    test("l'ecart cumule et le nombre de jours avec ecart", () async {
      clotures.clotures.addAll([
        cloture("c1", DateCalendaire(2026, 10, 21), 8000, 7500),
        cloture("c2", DateCalendaire(2026, 10, 22), 8000, 8000),
        cloture("c3", DateCalendaire(2026, 10, 23), 8000, 8200),
      ]);
      final historique = (await lire())!;
      expect(historique.ecartTotal, const Montant(-300));
      expect(historique.nombreDeJoursAvecEcart, 2);
    });

    test("la periode coupe les clotures trop anciennes", () async {
      clotures.clotures.addAll([
        cloture("vieille", DateCalendaire(2026, 10, 1), 8000, 8000),
        cloture("recente", DateCalendaire(2026, 10, 22), 8000, 8000),
      ]);
      final semaine = (await lire())!;
      expect(semaine.jours.map((jour) => jour.retenue.id), ["recente"]);
      final mois = (await lire(periode: PeriodeDeRapport.trenteJours))!;
      expect(mois.jours, hasLength(2));
    });

    test("un utilisateur disparu est nomme sans planter", () async {
      clotures.clotures.add(cloture("c1", aujourdhui, 8000, 8000, utilisateurId: "fantome"));
      final historique = (await lire())!;
      expect(historique.jours.single.clotureParNom, "Utilisateur inconnu");
    });

    test("sans cloture, l'historique est vide", () async {
      final historique = (await lire())!;
      expect(historique.estVide, isTrue);
      expect(historique.ecartTotal, Montant.zero);
    });
  });
}
