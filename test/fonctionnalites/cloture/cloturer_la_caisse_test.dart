import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/cloture/domaine/cas_d_usage/cloturer_la_caisse.dart";
import "package:go_mystock/fonctionnalites/cloture/domaine/entites/cloture_de_caisse.dart";
import "package:go_mystock/fonctionnalites/cloture/domaine/entites/erreurs_de_cloture.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/erreurs_de_vente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/mode_de_paiement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente_consultee.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/resultat.dart";

import "../../aides/depot_de_clotures_en_memoire.dart";
import "../../aides/depots_en_memoire.dart";

VenteConsultee vente(
  String id,
  int total,
  ModeDePaiement mode, {
  DateTime? creeLe,
  StatutDeVente statut = StatutDeVente.validee,
}) {
  return VenteConsultee(
    id: id,
    creeLe: creeLe ?? DateTime.utc(2026, 10, 23, 9),
    utilisateurId: "utilisateur-1",
    total: Montant(total),
    modeDePaiement: mode,
    statut: statut,
    lignes: const [],
  );
}

void main() {
  late DepotDeVentesEnMemoire ventes;
  late DepotDeCloturesEnMemoire clotures;
  late CloturerLaCaisse cas;

  setUp(() {
    ventes = DepotDeVentesEnMemoire();
    clotures = DepotDeCloturesEnMemoire();
    cas = CloturerLaCaisse(
      depotDeVentes: ventes,
      depotDeClotures: clotures,
      horloge: HorlogeFixe(DateTime.utc(2026, 10, 23, 18)),
      generateur: GenerateurSequentiel(),
    );
    ventes.consultees.addAll([
      vente("v1", 5000, ModeDePaiement.especes),
      vente("v2", 3000, ModeDePaiement.wave),
      vente("v3", 2000, ModeDePaiement.especes),
      vente("v4", 9000, ModeDePaiement.especes, statut: StatutDeVente.annulee),
      vente("v5", 7000, ModeDePaiement.especes, creeLe: DateTime.utc(2026, 10, 22, 9)),
    ]);
  });

  Future<Resultat<ClotureDeCaisse>> cloturerAvec({
    int fond = 0,
    int comptees = 7000,
    Role role = Role.vendeur,
    String? note,
  }) {
    return cas.cloturer(
      boutiqueId: "boutique-1",
      emplacementId: "emplacement-1",
      utilisateurId: "utilisateur-1",
      role: role,
      fondDeCaisse: Montant(fond),
      especesComptees: Montant(comptees),
      note: note,
    );
  }

  group("CloturerLaCaisse", () {
    test("l'apercu compte les ventes validees du jour par mode, sans les annulees", () async {
      final resultat = await cas.apercu(boutiqueId: "boutique-1", role: Role.vendeur);
      final apercu = resultat.valeurOuNull!;
      expect(apercu.nombreDeVentes, 3);
      expect(apercu.totalDesVentes, const Montant(10000));
      expect(apercu.especesDesVentes, const Montant(7000));
      expect(apercu.nombreAnnulees, 1);
      expect(apercu.totalAnnule, const Montant(9000));
    });

    test("les especes attendues ajoutent le fond de caisse", () async {
      final apercu = (await cas.apercu(boutiqueId: "boutique-1", role: Role.vendeur)).valeurOuNull!;
      expect(apercu.especesAttendues(const Montant(2000)), const Montant(9000));
    });

    test("une caisse juste a un ecart de zero", () async {
      final resultat = await cloturerAvec();
      final cloture = resultat.valeurOuNull!;
      expect(cloture.estJuste, isTrue);
      expect(clotures.clotures, hasLength(1));
    });

    test("il manque de l'argent : l'ecart est negatif", () async {
      final resultat = await cloturerAvec(comptees: 6500);
      final cloture = resultat.valeurOuNull!;
      expect(cloture.ecart, const Montant(-500));
    });

    test("le fond de caisse est ajoute aux especes attendues", () async {
      final resultat = await cloturerAvec(fond: 3000, comptees: 10000);
      final cloture = resultat.valeurOuNull!;
      expect(cloture.especesAttendues, const Montant(10000));
      expect(cloture.estJuste, isTrue);
    });

    test("trop d'argent : l'ecart est positif et la note est nettoyee", () async {
      final resultat = await cloturerAvec(comptees: 7200, note: "  monnaie rendue en trop ");
      final cloture = resultat.valeurOuNull!;
      expect(cloture.ecart, const Montant(200));
      expect(cloture.note, "monnaie rendue en trop");
    });

    test("une note vide n'est pas enregistree", () async {
      final resultat = await cloturerAvec(note: "   ");
      expect(resultat.valeurOuNull!.note, isNull);
    });

    test("un montant negatif est refuse sans rien enregistrer", () async {
      final resultat = await cloturerAvec(comptees: -1);
      expect(resultat.erreurOuNull, isA<ClotureInvalide>());
      expect(clotures.clotures, isEmpty);
    });

    test("un role sans droit de vente ne cloture pas", () async {
      final resultat = await cloturerAvec(role: Role.magasinier);
      expect(resultat.erreurOuNull, isA<PermissionRefusee>());
      final apercu = await cas.apercu(boutiqueId: "boutique-1", role: Role.magasinier);
      expect(apercu.erreurOuNull, isA<PermissionRefusee>());
    });

    test("la derniere cloture du jour fait foi quand on cloture deux fois", () async {
      await cloturerAvec(comptees: 6000);
      await cloturerAvec(comptees: 7000);
      final derniere = await cas.derniereDuJour(boutiqueId: "boutique-1");
      expect(derniere!.especesComptees, const Montant(7000));
      expect(clotures.clotures, hasLength(2));
    });
  });
}
