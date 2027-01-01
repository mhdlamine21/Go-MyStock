import "package:go_mystock/fonctionnalites/reception/domaine/depots/depot_de_receptions.dart";
import "package:go_mystock/fonctionnalites/reception/domaine/entites/reception.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/depots/depot_de_stock.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/lot.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/mouvement_de_stock.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/depots/depot_de_ventes.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente_consultee.dart";
import "package:go_mystock/noyau/identifiants/generateur_d_identifiants.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";
import "package:go_mystock/noyau/types/quantite.dart";

class DepotDeStockEnMemoire implements DepotDeStock {
  final Map<String, List<LotDisponible>> lotsParDeclinaison = {};
  final List<MouvementDeStock> mouvementsEnregistres = [];

  void ajouterLot({
    required String declinaisonId,
    required String lotId,
    required int stock,
    DateCalendaire? datePeremption,
    DateTime? dateDeReception,
  }) {
    final lot = Lot(
      id: lotId,
      declinaisonId: declinaisonId,
      numeroDeLot: "L-$lotId",
      dateDeReception: dateDeReception ?? DateTime.utc(2026, 9, 1),
      datePeremption: datePeremption,
    );
    final lots = lotsParDeclinaison.putIfAbsent(declinaisonId, () => []);
    lots.add(LotDisponible(lot: lot, stock: Quantite(stock)));
  }

  @override
  Future<void> enregistrerOperation({
    required String operationId,
    required List<MouvementDeStock> mouvements,
  }) async {
    mouvementsEnregistres.addAll(mouvements);
  }

  @override
  Future<List<LotDisponible>> lotsDisponibles(String declinaisonId) async {
    return List<LotDisponible>.of(lotsParDeclinaison[declinaisonId] ?? const []);
  }

  @override
  Future<Quantite> stockTotal(String declinaisonId) async {
    var total = Quantite.zero;
    for (final lot in lotsParDeclinaison[declinaisonId] ?? const <LotDisponible>[]) {
      total = total + lot.stock;
    }
    return total;
  }
}

class DepotDeVentesEnMemoire implements DepotDeVentes {
  final List<Vente> ventes = [];
  final List<MouvementDeStock> mouvements = [];

  @override
  Future<void> enregistrerVente({
    required Vente vente,
    required List<MouvementDeStock> mouvements,
  }) async {
    ventes.add(vente);
    this.mouvements.addAll(mouvements);
  }

  final List<VenteConsultee> consultees = [];
  final List<String> annulees = [];
  final List<MouvementDeStock> mouvementsInverses = [];

  @override
  Future<List<VenteConsultee>> ventesDepuis({
    required String boutiqueId,
    required DateTime debut,
  }) async {
    return consultees;
  }

  @override
  Future<VenteConsultee?> trouverVente(String venteId) async {
    for (final vente in consultees) {
      if (vente.id == venteId) {
        return vente;
      }
    }
    return null;
  }

  @override
  Future<List<MouvementDeStock>> mouvementsDeLaVente(String venteId) async {
    return mouvements.where((mouvement) => mouvement.operationId == venteId).toList();
  }

  @override
  Future<void> enregistrerAnnulation({
    required String venteId,
    required String operationId,
    required List<MouvementDeStock> mouvements,
  }) async {
    annulees.add(venteId);
    mouvementsInverses.addAll(mouvements);
  }
}

class GenerateurSequentiel implements GenerateurDIdentifiants {
  int _compteur = 0;

  @override
  String suivant() {
    _compteur += 1;
    return "id-$_compteur";
  }
}

class DepotDeReceptionsEnMemoire implements DepotDeReceptions {
  final List<Reception> receptions = [];

  @override
  Future<void> enregistrerReception(Reception reception) async {
    receptions.add(reception);
  }

  @override
  Future<int> nombreDeLotsDuJour({required String boutiqueId, required String prefixe}) async {
    var total = 0;
    for (final reception in receptions) {
      for (final lot in reception.lots) {
        if (lot.numeroDeLot.startsWith(prefixe)) {
          total += 1;
        }
      }
    }
    return total;
  }
}
