import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/reception/domaine/cas_d_usage/recevoir_marchandise.dart";
import "package:go_mystock/fonctionnalites/reception/domaine/entites/demande_de_reception.dart";
import "package:go_mystock/fonctionnalites/reception/domaine/entites/erreurs_de_reception.dart";
import "package:go_mystock/fonctionnalites/reception/domaine/entites/ligne_de_reception.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/erreurs_de_vente.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

import "../../aides/depots_en_memoire.dart";

LigneDeReception ligne({
  int nombre = 5,
  int taille = 24,
  int cout = 400,
  String? numero,
  DateCalendaire? peremption,
  int diviseur = 1,
}) {
  return LigneDeReception(
    declinaisonId: "A",
    libelle: "produit A",
    nombreDeConditionnements: nombre,
    tailleDuConditionnement: taille,
    coutUnitaire: Montant(cout),
    numeroDeLot: numero,
    datePeremption: peremption,
    diviseurDePrix: diviseur,
  );
}

DemandeDeReception demande(List<LigneDeReception> lignes, {Role role = Role.magasinier}) {
  return DemandeDeReception(
    receptionId: "reception-1",
    boutiqueId: "boutique-1",
    emplacementId: "emplacement-1",
    utilisateurId: "utilisateur-1",
    role: role,
    lignes: lignes,
    fournisseurNom: "  Grossiste Thies  ",
  );
}

void main() {
  late DepotDeReceptionsEnMemoire depot;
  late RecevoirMarchandise cas;

  setUp(() {
    depot = DepotDeReceptionsEnMemoire();
    cas = RecevoirMarchandise(
      depotDeReceptions: depot,
      horloge: HorlogeFixe(DateTime.utc(2026, 10, 18, 9)),
      generateur: GenerateurSequentiel(),
    );
  });

  group("RecevoirMarchandise", () {
    test("5 cartons de 24 donnent 120 pieces en stock", () async {
      final resultat = await cas.executer(demande([ligne()]));
      final reception = resultat.valeurOuNull!;
      expect(reception.mouvements.single.variation, const Quantite(120));
      expect(reception.mouvements.single.type, TypeDeMouvement.reception);
      expect(reception.mouvements.single.operationId, "reception-1");
    });

    test("cree un lot et son cout, et calcule la valeur recue", () async {
      final resultat = await cas.executer(
        demande([ligne(cout: 400), ligne(nombre: 1, taille: 10)]),
      );
      final reception = resultat.valeurOuNull!;
      expect(reception.lots.length, 2);
      expect(reception.coutsParLot.length, 2);
      expect(reception.coutsParLot[reception.lots.first.id], const Montant(400));
      expect(reception.valeurTotale, const Montant(120 * 400 + 10 * 400));
      expect(reception.fournisseurNom, "Grossiste Thies");
    });

    test("le mouvement vise le lot cree", () async {
      final reception = (await cas.executer(demande([ligne()]))).valeurOuNull!;
      expect(reception.mouvements.single.lotId, reception.lots.single.id);
    });

    test("garde le numero de lot saisi, sinon en genere un", () async {
      final avec = (await cas.executer(demande([ligne(numero: " LOT-42 ")]))).valeurOuNull!;
      final sans = (await cas.executer(demande([ligne()]))).valeurOuNull!;
      expect(avec.lots.single.numeroDeLot, "LOT-42");
      expect(sans.lots.single.numeroDeLot, startsWith("2026-10-18-"));
    });

    test("produit au poids : 10 sacs de 25 kg, cout par kilo", () async {
      final reception = (await cas.executer(
        demande([ligne(nombre: 10, taille: 25000, cout: 300, diviseur: 1000)]),
      )).valeurOuNull!;
      expect(reception.mouvements.single.variation, const Quantite(250000));
      expect(reception.valeurTotale, const Montant(75000));
    });

    test("refuse un produit deja perime, accepte celui qui expire aujourd'hui", () async {
      final perime = await cas.executer(demande([ligne(peremption: DateCalendaire(2026, 10, 17))]));
      expect(perime.erreurOuNull, isA<LotDejaExpire>());

      final limite = await cas.executer(demande([ligne(peremption: DateCalendaire(2026, 10, 18))]));
      expect(limite.estSucces, isTrue);
    });

    test("le vendeur ne peut pas receptionner", () async {
      final resultat = await cas.executer(demande([ligne()], role: Role.vendeur));
      expect(resultat.erreurOuNull, isA<PermissionRefusee>());
      expect(depot.receptions, isEmpty);
    });

    test("refuse reception vide, quantite nulle ou cout negatif", () async {
      expect((await cas.executer(demande([]))).erreurOuNull, isA<ReceptionInvalide>());
      expect(
        (await cas.executer(demande([ligne(nombre: 0)]))).erreurOuNull,
        isA<ReceptionInvalide>(),
      );
      expect(
        (await cas.executer(demande([ligne(taille: 0)]))).erreurOuNull,
        isA<ReceptionInvalide>(),
      );
      expect(
        (await cas.executer(demande([ligne(cout: -1)]))).erreurOuNull,
        isA<ReceptionInvalide>(),
      );
      expect(depot.receptions, isEmpty);
    });

    test("une ligne invalide n'enregistre aucune ligne valide", () async {
      final resultat = await cas.executer(demande([ligne(), ligne(nombre: 0)]));
      expect(resultat.estEchec, isTrue);
      expect(depot.receptions, isEmpty);
    });
  });
}
